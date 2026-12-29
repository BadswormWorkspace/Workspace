"""Build a Scrap Arena base in Blender, cut it into 0.5 m cubes and export it.

The shared pipeline of the M2 bases (R03, R07, M04), adapted from
art/vehicle/build_vehicle.py, which stays the source of the vehicle. A base
script creates a BaseBuild, which starts an empty scene, adds its parts and
volume proxies and declares its ports, hangers, keep-clear volumes, pivots
and placements, then calls finish(), which:
  1. claims the cubes of each module type: the 0.5 m cells its proxies fill by
     at least a threshold, a cell going to the first type in the build order
     that claims it, the core's cells kept free;
  2. generates the skin anchors on the body types (art/shared/attachments.py),
     leaving out any whose p or seat lies in a keep-clear volume, at any
     placement; a hanger the base script declares is kept, for verify_base.py
     to fail if it lies in one;
  3. cuts each type's parts into one piece per cube by a boolean intersection
     with the cube, the cut faces getting the dark "cut" material. Geometry in
     a cell that is no cube of the base joins the nearest cube's piece; geometry
     in another type's cube or a core cell, or too far from any cube, is
     dropped, and its triangles are counted. Unlike the vehicle's cut, a cell
     that is no cube of the type is cut a hair smaller on the sides it shares
     with the type's cubes (see cutting_box), so a surface lying on the grid
     there is cut once, into the cube's piece, and not again as a sliver;
  4. exports each type's pieces, each centred on its cube and named
     cell_x_y_z after the cube's cell in module space, to <models_dir>/<type>.glb,
     then, once every export has succeeded, removes the other glbs in
     <models_dir>, and their .import files: those of an earlier run, of a type
     that is gone or that now has no pieces (a failed export removes none of
     them, but the types exported before it keep their rewritten glbs);
  5. writes the layout JSON, each type's occupancy shapes in it, and saves the
     editable scene to the .blend.

Each type's occupancy (m2-occupancy-design.md, goal 1) is a few convex shapes
that hold its whole model, for the game to refuse overlapping mounts and to
reduce joint arcs. A type with shapes authored by BaseBuild.occupancy takes
those, and its proxies only claim its cubes; a type with none takes each of
its proxies as a shape. The layout keeps each shape as the corners of its
convex hull, at most OCCUPANCY_POINTS of them, in the type's module space.
verify_base.py checks that they hold every vertex of the type's parts.

A skin anchor seats only on its own type: the surface its probe lands on (the
centre ray of a face, its own ray for an edge or a corner, a hanger's ray)
must be a part of the anchor's type, so a piece on it never rests on another
module, which may come off without it.

The core is the game's own module type (game/data/modules/core.tres, 2 x 2 x
2 cubes). The core cells given to finish must be its cubes where it is placed:
finish adds its placement to the design, on the lowest core cell facing -z,
as the vehicle's layout has it, unless the base script placed it already.

Everything a base script gives BaseBuild is in the base's design space, the
space its parts are modelled in: Godot's axes, x right, y up, -z forward, in
metres, cell (x, y, z) spanning [x, x + 1] * CELL on each axis. The layout
gives positions in each type's module space: the design-space position less
the type's origin cell times CELL. A type's origin is its lowest cell on each
axis, as in art/vehicle/vehicle_layout.json.

A type may be placed more than once, as the vehicle's wheel is. It is modelled
once, where its first placement puts it: at its origin, facing -z. Its other
placements are copies, which the game turns by their facing about the origin
cube's centre (RobotModule.facing_basis in game/scripts/robots/robot_module.gd).
The copies count when cubes are claimed, when anchors are cast and when the
base is checked and drawn.

The saved .blend also holds a text block, base_build.json, with the layout,
the body types, the core cells and where the glbs are, which verify_base.py
and cel_preview.py read.
"""

import json
import math
import os
import re
import sys
import traceback
from pathlib import Path

import bmesh
import bpy
import numpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import attachments  # noqa: E402
from attachments import CELL, SurfaceCaster  # noqa: E402
from modelling import Builder, b, bm_box, bm_cylinder, bm_oriented_box, godot, make_material  # noqa: E402

FORWARD = (0, 0, -1)
BACKWARD = (0, 0, 1)
SIDES = (-1, 1)
# Proxy samples per cell along each axis.
SAMPLES = 4
# The cutting box is this much larger (or smaller) than its cell, so that no
# model face lies exactly on a cutting face.
CUT_GROW = 1e-4
# Geometry in a cell that is no cube joins the nearest cube up to this far away.
JOIN_REACH = CELL * 2.5
# The material slots of art/vehicle/build_vehicle.py make_materials(), as
# (sRGB colour, metallic, roughness), and the dark material of cut faces.
SLOT_MATERIALS = {
    "paint": ((0.70, 0.71, 0.66), 0.05, 0.55),
    "panel": ((0.46, 0.48, 0.46), 0.05, 0.6),
    "steel": ((0.30, 0.31, 0.33), 0.7, 0.4),
    "track": ((0.17, 0.17, 0.18), 0.5, 0.75),
    "rubber": ((0.09, 0.09, 0.09), 0.0, 0.9),
    "accent": ((0.93, 0.55, 0.12), 0.05, 0.5),
    "glass": ((0.10, 0.22, 0.27), 0.3, 0.15),
    "marking": ((0.90, 0.90, 0.86), 0.0, 0.6),
    "lamp": ((0.95, 0.92, 0.78), 0.1, 0.2),
}
SLOTS = list(SLOT_MATERIALS)
CUT_MATERIAL = ((0.16, 0.13, 0.11), 0.2, 0.85)
# The text block of the saved .blend that holds the build's data.
BUILD_TEXT = "base_build.json"
# Blender's axes from Godot's: Blender is z up and -y forward.
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
# How many decimals the layout keeps.
DECIMALS = 6
# The game's core module type, whose cubes the core cells must be.
CORE_TYPE = Path(__file__).resolve().parents[2] / "game" / "data" / "modules" / "core.tres"
# The most corners an occupancy shape's hull may keep in the layout.
OCCUPANCY_POINTS = 64
# A point this close to the convex hull of the others is no corner of a hull.
HULL_TOLERANCE = 1e-6


# --- Placements ----------------------------------------------------------------

def facing_matrix(facing):
    """The rotation that turns module space (facing -z) to a facing, as
    RobotModule.facing_basis does in the game."""
    facing = tuple(facing)
    if facing == (0, 1, 0):
        return Matrix.Rotation(math.pi / 2, 3, "X")
    if facing == (0, -1, 0):
        return Matrix.Rotation(-math.pi / 2, 3, "X")
    return Matrix.Rotation(math.atan2(-facing[0], -facing[2]), 3, "Y")


def place_cell(placement, offset):
    """The design cell a placement puts a cube's module-space cell in."""
    turned = facing_matrix(placement["facing"]) @ Vector(offset)
    return tuple(placement["cell"][i] + round(turned[i]) for i in range(3))


def place_point(placement, point):
    """The design-space position a placement puts a module-space point at: the
    module turns about the centre of its origin cube."""
    half = Vector((CELL / 2,) * 3)
    return Vector(placement["cell"]) * CELL + half + facing_matrix(placement["facing"]) @ (Vector(point) - half)


def unplace_point(placement, point):
    """The module-space position of a design-space point, for a placement."""
    half = Vector((CELL / 2,) * 3)
    turn = facing_matrix(placement["facing"]).transposed()
    return turn @ (Vector(point) - Vector(placement["cell"]) * CELL - half) + half


def split_placements(type_id, origin, design):
    """A type's placement where it is modelled (at its origin, facing -z) and
    its other placements."""
    placements = [entry for entry in design if entry["type"] == type_id]
    modelled = next((entry for entry in placements
                     if tuple(entry["cell"]) == tuple(origin) and tuple(entry["facing"]) == FORWARD), None)
    if modelled is None:
        raise ValueError(f"{type_id} has no placement where it is modelled, cell {list(origin)} facing "
                         f"{list(FORWARD)}; its placements: {placements}")
    return modelled, [entry for entry in placements if entry is not modelled]


def copy_matrix(origin, placement):
    """The Blender-space transform that carries a type's parts from where they
    are modelled to another placement."""
    turn = facing_matrix(placement["facing"])
    shift = place_point(placement, Vector()) - turn @ (Vector(origin) * CELL)
    matrix = (TO_BLENDER @ turn @ TO_BLENDER.transposed()).to_4x4()
    matrix.translation = TO_BLENDER @ shift
    return matrix


def place_hull(placement, points):
    """The design-space corners of a type's occupancy hull where a placement
    puts the type: a copy reads its type's hulls through its facing, as ports
    do."""
    return [place_point(placement, point) for point in points]


def drawn_parts(types, origins, design):
    """(object, matrix) pairs for every part of the types, where each of their
    placements draws it."""
    placed = []
    for type_id in types:
        _modelled, copies = split_placements(type_id, origins[type_id], design)
        matrices = [Matrix.Identity(4)] + [copy_matrix(origins[type_id], copy) for copy in copies]
        for obj in part_objects(type_id):
            placed.extend((obj, matrix) for matrix in matrices)
    return placed


def part_objects(type_id, solid_only=False):
    collection = bpy.data.collections.get(type_id)
    objects = [obj for obj in collection.objects if "slot" in obj] if collection else []
    return [obj for obj in objects if obj["solid"]] if solid_only else objects


# --- Cubes from proxies ----------------------------------------------------------

def blender_box(lo, hi):
    """A Godot-space box as a Blender-space one, as (min, max)."""
    return Vector((lo[0], -hi[2], lo[1])), Vector((hi[0], -lo[2], hi[1]))


def cell_bounds(cell):
    """A cell's box in Blender coordinates, as (min, max)."""
    return blender_box([c * CELL for c in cell], [(c + 1) * CELL for c in cell])


def cutting_box(cell, cubes):
    """The box a cell is cut with, in Blender coordinates. A cube of the type
    is grown by CUT_GROW on every side, as in the vehicle's cut. Any other cell
    is grown too, except on the sides it shares with one of the type's cubes,
    where it is shrunk by as much: there the two boxes meet exactly, and a
    surface lying on the grid between them is cut into the cube's piece only."""
    lo, hi = [], []
    for i in range(3):
        below = tuple(cell[k] - (k == i) for k in range(3))
        above = tuple(cell[k] + (k == i) for k in range(3))
        other = cell not in cubes
        lo.append(cell[i] * CELL + (CUT_GROW if other and below in cubes else -CUT_GROW))
        hi.append((cell[i] + 1) * CELL + (-CUT_GROW if other and above in cubes else CUT_GROW))
    return blender_box(lo, hi)


def cell_center(cell):
    return b(*[(c + 0.5) * CELL for c in cell])


def cells_in(bounds_min, bounds_max):
    """Every cell touching a Blender-space box."""
    lo = (bounds_min.x, bounds_min.z, -bounds_max.y)
    hi = (bounds_max.x, bounds_max.z, -bounds_min.y)
    ranges = [range(math.floor(lo[i] / CELL), math.ceil(hi[i] / CELL)) for i in range(3)]
    return [(x, y, z) for x in ranges[0] for y in ranges[1] for z in ranges[2]]


def object_bounds(objects):
    corners = [obj.matrix_world @ Vector(c) for obj in objects for c in obj.bound_box]
    return (Vector(min(c[i] for c in corners) for i in range(3)), Vector(max(c[i] for c in corners) for i in range(3)))


def inside(trees, point):
    for tree in trees:
        location, normal, _index, _distance = tree.find_nearest(point)
        if location is not None and (location - point).dot(normal) > 0.0:
            return True
    return False


def find_cubes(type_id, claimed, threshold):
    """The cells the type's proxies fill by at least the threshold, leaving
    out claimed cells."""
    collection = bpy.data.collections.get(f"{type_id}_proxy")
    if collection is None or not collection.objects:
        raise ValueError(f"{type_id} has no proxy")
    depsgraph = bpy.context.evaluated_depsgraph_get()
    trees = [BVHTree.FromObject(obj, depsgraph) for obj in collection.objects]
    cubes = []
    for cell in cells_in(*object_bounds(collection.objects)):
        if cell in claimed:
            continue
        lo, hi = cell_bounds(cell)
        hits = 0
        for i in range(SAMPLES):
            for j in range(SAMPLES):
                for k in range(SAMPLES):
                    t = Vector(((i + 0.5) / SAMPLES, (j + 0.5) / SAMPLES, (k + 0.5) / SAMPLES))
                    hits += inside(trees, Vector(lo[n] + (hi[n] - lo[n]) * t[n] for n in range(3)))
        if hits / SAMPLES ** 3 >= threshold:
            cubes.append(cell)
    return sorted(cubes)


# --- Cutting the model into pieces ------------------------------------------------

class Island:
    """One connected piece of a part's evaluated mesh, in Blender space."""

    def __init__(self, verts, faces, material, smooth):
        self.verts = verts
        self.faces = faces
        self.material = material
        self.smooth = smooth
        self.lo = Vector(min(v[i] for v in verts) for i in range(3))
        self.hi = Vector(max(v[i] for v in verts) for i in range(3))

    def overlaps(self, lo, hi):
        return all(self.lo[i] <= hi[i] and self.hi[i] >= lo[i] for i in range(3))


def islands_of(type_id):
    """The connected pieces of a type's parts, each with its slot's index."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    islands = []
    for obj in part_objects(type_id):
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bm.transform(obj.matrix_world)
        evaluated.to_mesh_clear()
        material = SLOTS.index(obj["slot"])
        seen = set()
        for start in bm.faces:
            if start.index in seen:
                continue
            group, stack = [], [start]
            seen.add(start.index)
            while stack:
                face = stack.pop()
                group.append(face)
                for edge in face.edges:
                    for other in edge.link_faces:
                        if other.index not in seen:
                            seen.add(other.index)
                            stack.append(other)
            verts = sorted({v for f in group for v in f.verts}, key=lambda v: v.index)
            index = {v: i for i, v in enumerate(verts)}
            islands.append(Island([v.co.copy() for v in verts], [[index[v] for v in f.verts] for f in group],
                                  material, [f.smooth for f in group]))
        bm.free()
    return islands


def triangle_count(mesh):
    return sum(len(polygon.vertices) - 2 for polygon in mesh.polygons)


class Cutter:
    """Intersects groups of islands with one box at a time. `slots` are the
    materials of SLOTS, in order, then the cut material."""

    def __init__(self, slots):
        self.slots = list(slots)
        self.unbuilt = 0  # faces cut() could not rebuild (a duplicate or degenerate one), counted at each cell cut
        self.operand = bpy.data.objects.new("cut_operand", bpy.data.meshes.new("cut_operand"))
        self.box = bpy.data.objects.new("cut_box", bpy.data.meshes.new("cut_box"))
        self.scratch = bpy.data.collections.new("cutting")
        bpy.context.scene.collection.children.link(self.scratch)
        for obj in (self.operand, self.box):
            self.scratch.objects.link(obj)
            for material in self.slots:
                obj.data.materials.append(material)
        self.operand.hide_render = True
        modifier = self.box.modifiers.new("Intersect", "BOOLEAN")
        modifier.operation = "INTERSECT"
        modifier.solver = "EXACT"
        modifier.use_self = True
        modifier.use_hole_tolerant = True
        modifier.material_mode = "INDEX"
        modifier.object = self.operand

    def cut(self, islands, lo, hi):
        """The mesh of the islands inside a Blender-space box, or None."""
        near = [island for island in islands if island.overlaps(lo, hi)]
        if not near:
            return None
        operand = bmesh.new()
        for island in near:
            verts = [operand.verts.new(v) for v in island.verts]
            for face, smooth in zip(island.faces, island.smooth):
                try:
                    new = operand.faces.new([verts[i] for i in face])
                except ValueError:
                    self.unbuilt += 1
                    continue
                new.material_index = island.material
                new.smooth = smooth
        old_operand = self.operand.data
        self.operand.data = self._mesh_from(operand, "cut_operand")
        bpy.data.meshes.remove(old_operand)
        box = bm_box((0, 0, 0), (1, 1, 1))
        for vert in box.verts:
            vert.co = Vector(lo[n] + (hi[n] - lo[n]) * (vert.co[n] - [0, -1, 0][n]) for n in range(3))
        for face in box.faces:
            face.material_index = len(self.slots) - 1
        old_box = self.box.data
        self.box.data = self._mesh_from(box, "cut_box")
        bpy.data.meshes.remove(old_box)
        depsgraph = bpy.context.evaluated_depsgraph_get()
        depsgraph.update()
        result = bpy.data.meshes.new_from_object(self.box.evaluated_get(depsgraph))
        if len(result.polygons) == 0:
            bpy.data.meshes.remove(result)
            return None
        return result

    def _mesh_from(self, bm, name):
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for material in self.slots:
            mesh.materials.append(material)
        return mesh

    def remove(self):
        for obj in (self.operand, self.box):
            mesh = obj.data
            bpy.data.objects.remove(obj)
            bpy.data.meshes.remove(mesh)
        bpy.data.collections.remove(self.scratch)


def destinations(cells, cubes, others):
    """Where each cell's geometry goes, as (cell, cube): the cell itself for a
    cube of the type, the nearest cube for a cell that is no cube of the base,
    or None, dropped, for another type's cube or a core cell (`others`) or a
    cell beyond JOIN_REACH of every cube."""
    cube_set = set(cubes)
    for cell in cells:
        if cell in cube_set:
            yield cell, cell
            continue
        if cell in others:
            yield cell, None
            continue
        centre = cell_center(cell)
        nearest = min(cubes, key=lambda c: ((cell_center(c) - centre).length, c))
        yield cell, (nearest if (cell_center(nearest) - centre).length <= JOIN_REACH else None)


def cut_type(islands, cubes, others, cutter, keep=True):
    """Cuts a type's islands by cell. Returns the meshes of each cube, and how
    many triangles of the cut are dropped. With keep=False only the dropped
    cells are cut, to count them."""
    pieces = {cell: [] for cell in cubes}
    cube_set = set(cubes)
    lo = Vector(min(i.lo[n] for i in islands) for n in range(3))
    hi = Vector(max(i.hi[n] for i in islands) for n in range(3))
    dropped = 0
    for cell, cube in destinations(cells_in(lo, hi), cubes, others):
        if cube is not None and not keep:
            continue
        mesh = cutter.cut(islands, *cutting_box(cell, cube_set))
        if mesh is None:
            continue
        if cube is None:
            dropped += triangle_count(mesh)
            bpy.data.meshes.remove(mesh)
        else:
            pieces[cube].append(mesh)
    return pieces, dropped


def piece_object(type_id, cell, origin, meshes, collection, slots):
    """Joins a cube's meshes into one object centred on the cube."""
    bm = bmesh.new()
    for mesh in meshes:
        bm.from_mesh(mesh)
        bpy.data.meshes.remove(mesh)
    bmesh.ops.translate(bm, vec=-cell_center(cell), verts=bm.verts)
    local = tuple(cell[i] - origin[i] for i in range(3))
    name = "cell_%d_%d_%d" % local
    mesh = bpy.data.meshes.new(f"{type_id}.{name}")
    bm.to_mesh(mesh)
    bm.free()
    for material in slots:
        mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj


def export_pieces(path, objects):
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_animations=False)


# --- The layout ------------------------------------------------------------------

def num(value):
    return round(float(value), DECIMALS) + 0.0


def vec(values):
    return [num(v) for v in values]


def anchor_id(anchor):
    names = "".join(("+" if sum(f) > 0 else "-") + "xyz"[attachments.axis_of(f)] for f in anchor["faces"])
    return f"{anchor['kind']}_{'_'.join(str(c) for c in anchor['cell'])}_{names}"


def core_cubes(path=CORE_TYPE):
    """The core's cubes in its module space, read from the game's core type."""
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("cubes = "):
            return [tuple(int(v) for v in found)
                    for found in re.findall(r"Vector3i\((-?\d+), (-?\d+), (-?\d+)\)", line)]
    raise ValueError(f"{path} lists no cubes")


def inside_keep_clear(volume, point):
    """True when a point lies in a keep-clear volume, both in the volume's
    type's module space."""
    d = Vector(point) - Vector(volume["center"])
    if volume["shape"] == "box":
        return all(abs(d[i]) <= volume["size"][i] / 2 for i in range(3))
    axis = Vector(volume["axis"]).normalized()
    along = d.dot(axis)
    return abs(along) <= volume["half_length"] and (d - axis * along).length <= volume["radius"]


def box_corners(lo, hi):
    """The eight corners of the box from lo to hi, for bm_points."""
    return [(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]


def bm_points(points):
    """Bare vertices at design-space points, for BaseBuild.occupancy, which
    takes their convex hull."""
    bm = bmesh.new()
    for point in points:
        bm.verts.new(b(*point))
    return bm


def bm_round(center, axis, radius, length, segments=16):
    """A prism of `segments` flat sides that all touch a circle of radius about
    the axis, for BaseBuild.occupancy: it holds a round part of that radius,
    which a cylinder through the circle would cut across between its corners."""
    return bm_cylinder(center, axis, radius / math.cos(math.pi / segments), length, segments=segments)


def add_hull(bm, points):
    """Adds the convex hull of points to bm as bmesh.ops.convex_hull makes it,
    which keeps a point on an edge or a side of the hull as a vertex; returns
    the hull's faces."""
    verts = [bm.verts.new(Vector(point)) for point in points]
    result = bmesh.ops.convex_hull(bm, input=verts)
    loose = {v for v in result["geom_interior"] + result["geom_unused"] if isinstance(v, bmesh.types.BMVert)}
    bmesh.ops.delete(bm, geom=list(loose), context="VERTS")
    return [f for f in result["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid]


def within_hull(points, point, tolerance=HULL_TOLERANCE):
    """True when point lies inside the convex hull of points, or less than the
    tolerance outside it; False when the points are flat."""
    bm = bmesh.new()
    faces = add_hull(bm, points)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    bm.normal_update()
    planes = [(f.normal.copy(), f.normal.dot(f.verts[0].co)) for f in bm.faces if f.normal.length > 0.5]
    bm.free()
    return len(planes) >= 4 and all(n.dot(point) - d <= tolerance for n, d in planes)


def hull_corners(points):
    """The corners of the convex hull of points: its vertices, without those on
    an edge or a side of the hull of the others."""
    bm = bmesh.new()
    add_hull(bm, points)
    corners = [v.co.copy() for v in bm.verts]
    bm.free()
    i = 0
    while i < len(corners):
        rest = corners[:i] + corners[i + 1:]
        if within_hull(rest, corners[i]):
            corners = rest
        else:
            i += 1
    return corners


def convex_hull(points, bm=None, merge_flat=False):
    """The convex hull of points, added to bm (a new bmesh by default) in the
    points' own coordinates: its vertices are the hull's corners and its faces
    face out. merge_flat joins the triangles of each flat side into one face,
    so a wireframe of it draws the hull's edges only."""
    bm = bm if bm is not None else bmesh.new()
    faces = add_hull(bm, hull_corners(points))
    if merge_flat:
        edges = list({e for f in faces for e in f.edges})
        faces = bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(0.1), edges=edges)["region"]
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in faces if f.is_valid])
    bm.normal_update()
    return bm


def hull_points(points):
    """The corners of the convex hull of points, sorted."""
    bm = convex_hull(points)
    corners = sorted(tuple(v.co) for v in bm.verts)
    bm.free()
    return [Vector(c) for c in corners]


def is_flat(points, tolerance=1e-4):
    """True when points do not span three dimensions: fewer than four, or all
    within `tolerance` m (as a root of summed squares) of one plane."""
    found = numpy.array([tuple(p) for p in points], dtype=float).reshape(-1, 3)
    if len(found) < 4:
        return True
    return bool(numpy.linalg.svd(found - found.mean(axis=0), compute_uv=False)[-1] < tolerance)


def hull_planes(points):
    """The planes of the convex hull of points, as (outward unit normal, d)
    pairs: a point x lies inside when n.dot(x) - d <= 0 for every pair. Flat
    points have no solid hull, which would be an infinite slab: ValueError."""
    points = list(points)
    if is_flat(points):
        raise ValueError(f"the {len(points)} points are flat and have no hull planes")
    bm = convex_hull(points)
    planes = [(f.normal.copy(), f.normal.dot(f.verts[0].co)) for f in bm.faces if f.normal.length > 0.5]
    bm.free()
    return planes


def numbered(objects):
    """Objects named <module>.<kind>.<index>, in the order of their index."""
    return sorted(objects, key=lambda obj: int(obj.name.rsplit(".", 1)[1]))


def read_build(blend_text=BUILD_TEXT):
    """The build data a saved .blend holds, or None."""
    text = bpy.data.texts.get(blend_text)
    return json.loads(text.as_string()) if text else None


# --- The build -------------------------------------------------------------------

class BaseBuild:
    """A base under construction. See the module's docstring."""

    def __init__(self, name, models_dir, models_res, layout_path, blend_path):
        self.name = name
        self.models_dir = Path(models_dir)
        self.models_res = models_res
        self.layout_path = Path(layout_path)
        self.blend_path = Path(blend_path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.materials = {slot: make_material(slot, *SLOT_MATERIALS[slot]) for slot in SLOTS}
        self._builder = Builder(self.materials)
        self._proxy_count = {}
        self._occupancy_count = {}
        self.ports, self.hangers, self.keep_clear, self.design = [], [], [], []
        self.pivots = {}

    # --- Declaring the base ----------------------------------------------------

    def part(self, module, name, bm, slot, bevel=0.0, solid=True):
        """Adds a part of a module type, with a live bevel. solid=False marks
        tubes, lamps, hoops, mirrors and antennas, which skin never rests on."""
        if slot not in self.materials:
            raise ValueError(f"{module}.{name}: no material slot {slot!r}; the slots are {SLOTS}")
        obj = self._builder.part(module, name, bm, slot, bevel)
        obj["module"] = module
        obj["slot"] = slot
        obj["solid"] = bool(solid)
        return obj

    def proxy(self, module, bm):
        """Adds a closed, convex volume that claims cubes for a module type, as
        the vehicle's proxies do; a type may have several."""
        index = self._proxy_count.get(module, 0)
        self._proxy_count[module] = index + 1
        bm.normal_update()
        mesh = bpy.data.meshes.new(f"{module}.proxy.{index}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"{module}.proxy.{index}", mesh)
        self._builder.collection(f"{module}_proxy").objects.link(obj)
        obj.hide_render = True
        obj.display_type = "WIRE"

    def occupancy(self, module, bm, name=None):
        """Adds an authored convex shape to a module type's occupancy, named
        `name` in the layout (occupancy_<index> by default). A type with any
        authored shapes takes them for its occupancy, and its proxies still
        claim its cubes; a type with none takes each of its proxies."""
        index = self._occupancy_count.get(module, 0)
        self._occupancy_count[module] = index + 1
        mesh = bpy.data.meshes.new(f"{module}.occupancy.{index}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"{module}.occupancy.{index}", mesh)
        obj["occupancy_id"] = name or f"occupancy_{index}"
        self._builder.collection(f"{module}_occupancy").objects.link(obj)
        obj.hide_render = True
        obj.display_type = "WIRE"

    def port(self, module, id, cell, p, n, u):
        """Records an attachment port of a module type, on cell, with origin p,
        outward normal n and reference u, and draws a mount marker at p. The
        marker's parts are not solid, so checks measure the surface under it."""
        self.ports.append({"module": module, "id": id, "cell": tuple(cell), "p": Vector(p), "n": Vector(n),
                           "u": Vector(u)})
        self._mount_marker(module, f"port_{id}", Vector(p), Vector(n))

    def hanger(self, module, id, cell, p, n, u):
        """Records a skin anchor for a skirt, at p on a solid surface facing n."""
        self.hangers.append({"module": module, "id": id, "cell": tuple(cell), "p": Vector(p), "n": Vector(n),
                             "u": Vector(u)})

    def keep_clear_box(self, module, id, center, size):
        """Records a box, axis-aligned in module space, that no port or anchor
        may lie in: a moving part's sweep."""
        self.keep_clear.append({"module": module, "id": id, "shape": "box", "center": Vector(center),
                                "size": Vector(size)})

    def keep_clear_cylinder(self, module, id, center, axis, radius, half_length):
        """Records a cylinder that no port or anchor may lie in: a wheel's spin
        and travel, for example."""
        self.keep_clear.append({"module": module, "id": id, "shape": "cylinder", "center": Vector(center),
                                "axis": Vector(axis).normalized(), "radius": radius, "half_length": half_length})

    def pivot(self, module, p, axis, min_deg, max_deg, parent=None):
        """Records the joint a module type turns about, and its range. The
        parent is the module type it hangs from, which turns it along (a
        shin's is its thigh, a thigh's the torso); the layout keeps it."""
        if module in self.pivots:
            raise ValueError(f"{module} has a pivot already")
        self.pivots[module] = {"p": Vector(p), "axis": Vector(axis).normalized(), "min_deg": min_deg,
                               "max_deg": max_deg, "parent": parent}

    def place(self, type_id, cell, facing, mount=None):
        """Adds a module to the design, as in art/vehicle/vehicle_layout.json:
        the type's origin cell goes to cell, turned to facing."""
        entry = {"type": type_id, "cell": [int(c) for c in cell], "facing": [int(c) for c in facing]}
        if mount is not None:
            entry["mount"] = [int(c) for c in mount]
        self.design.append(entry)

    def _mount_marker(self, module, name, c, n):
        """The vehicle's mounting marker: a dark plate with an orange ring, a
        white cross and four bolts, on a face whose outward normal is one of
        +-x, +-y or +-z. Its parts are not solid."""
        if abs(n.y) > 0.5:
            u, v, axis = Vector((1, 0, 0)), Vector((0, 0, 1)), "y"
        elif abs(n.x) > 0.5:
            u, v, axis = Vector((0, 0, 1)), Vector((0, 1, 0)), "x"
        else:
            u, v, axis = Vector((1, 0, 0)), Vector((0, 1, 0)), "z"
        plate = bm_oriented_box(bmesh.new(), c + n * 0.008, (u * 0.17, v * 0.17, n * 0.008))
        self.part(module, f"{name}_plate", plate, "track", bevel=0.006, solid=False)
        ring = bm_cylinder(tuple(c + n * 0.02), axis, 0.11, 0.012, segments=24)
        self.part(module, f"{name}_ring", ring, "accent", solid=False)
        hub = bm_cylinder(tuple(c + n * 0.024), axis, 0.085, 0.012, segments=24)
        self.part(module, f"{name}_hub", hub, "track", solid=False)
        cross = bmesh.new()
        bm_oriented_box(cross, c + n * 0.032, (u * 0.06, v * 0.012, n * 0.004))
        bm_oriented_box(cross, c + n * 0.032, (u * 0.012, v * 0.06, n * 0.004))
        self.part(module, f"{name}_cross", cross, "marking", solid=False)
        heads = bmesh.new()
        for du in (-1, 1):
            for dv in (-1, 1):
                bm_cylinder(tuple(c + n * 0.022 + u * du * 0.13 + v * dv * 0.13), axis, 0.018, 0.014, segments=6,
                            bm=heads)
        self.part(module, f"{name}_bolts", heads, "steel", solid=False)

    # --- Finishing it ------------------------------------------------------------

    def finish(self, build_order, body_types, core_cells, thresholds, default_threshold=0.45):
        """Claims the cubes, generates the skin anchors, cuts and exports each
        type, writes the layout and saves the .blend (see the module's
        docstring). Returns {type: {"cubes", "pieces", "triangles",
        "dropped_triangles", "unbuilt_faces"}}."""
        self._check_types(build_order, body_types)
        core = sorted({tuple(c) for c in core_cells})
        self._place_core(core)

        # 1. Cubes: the first type to claim a cell keeps it, for each of its
        # placements.
        claimed = {cell: "core" for cell in core}
        cubes, origins, owned = {}, {}, {}
        for type_id in build_order:
            found = find_cubes(type_id, claimed, thresholds.get(type_id, default_threshold))
            if not found:
                raise ValueError(f"{type_id}'s proxies fill no free cell")
            origin = tuple(min(c[i] for c in found) for i in range(3))
            modelled, copies = split_placements(type_id, origin, self.design)
            owned[type_id] = {place_cell(placement, tuple(c[i] - origin[i] for i in range(3)))
                              for placement in [modelled] + copies for c in found}
            for cell in owned[type_id]:
                claimed.setdefault(cell, type_id)
            cubes[type_id], origins[type_id] = found, origin
            print(f"{type_id}: {len(found)} cubes, placements: {len(copies) + 1}")
        # Each type's occupancy, before anything is written.
        occupancy = {type_id: self._occupancy_shapes(type_id, Vector(origins[type_id]) * CELL)
                     for type_id in build_order}

        # 2. Skin anchors, cast against the whole base as drawn.
        caster = SurfaceCaster(drawn_parts(build_order, origins, self.design))
        body = set(body_types)
        occupied = set(claimed)
        anchors = {type_id: [] for type_id in build_order}
        volumes = self._placed_volumes(origins)
        for type_id in body_types:
            faces = attachments.generate_face_anchors(cubes[type_id], occupied, caster, body, type_id)
            generated = faces + attachments.generate_edge_anchors(faces, caster, body, type_id)
            blocked = [self._in_keep_clear(type_id, a, origins[type_id], volumes) for a in generated]
            left_out = [anchor_id({**a, "cell": [a["cell"][i] - origins[type_id][i] for i in range(3)]})
                        for a, inside in zip(generated, blocked) if inside]
            if left_out:
                print(f"{type_id}: anchors left out in keep-clear volumes: {', '.join(left_out)}")
            anchors[type_id] = [a for a, inside in zip(generated, blocked) if not inside]
        for hanger in self.hangers:
            offset = attachments.measure_offset(caster, hanger["p"], hanger["n"],
                                                attachments.seat_types(hanger["module"], body))
            if offset is None:
                raise ValueError(f"{hanger['module']}: hanger {hanger['id']} rests on no solid surface of its own "
                                 f"body type: its probe at {tuple(round(c, 3) for c in hanger['p'])} meets none")
            anchors[hanger["module"]].append({"kind": "hanger", "id": hanger["id"], "cell": hanger["cell"],
                                              "faces": [tuple(hanger["n"])], "offset": offset, "p": hanger["p"],
                                              "n": hanger["n"], "u": hanger["u"]})

        # 3 and 4. Cut each type into pieces and export them.
        slots = [self.materials[slot] for slot in SLOTS] + [make_material("cut", *CUT_MATERIAL)]
        cutter = Cutter(slots)
        report, entries, written = {}, {}, set()
        for type_id in build_order:
            origin = origins[type_id]
            unbuilt = cutter.unbuilt
            pieces, dropped = cut_type(islands_of(type_id), cubes[type_id], occupied - owned[type_id], cutter)
            unbuilt = cutter.unbuilt - unbuilt
            collection = bpy.data.collections.new(f"pieces_{type_id}")
            bpy.context.scene.collection.children.link(collection)
            objects = [piece_object(type_id, cell, origin, pieces[cell], collection, slots)
                       for cell in cubes[type_id] if pieces[cell]]
            if objects:
                export_pieces(self.models_dir / f"{type_id}.glb", objects)
                written.add(f"{type_id}.glb")
            triangles = sum(triangle_count(obj.data) for obj in objects)
            # Free the names for the next type's pieces.
            for obj in objects:
                mesh = obj.data
                bpy.data.objects.remove(obj)
                bpy.data.meshes.remove(mesh)
            bpy.data.collections.remove(collection)
            report[type_id] = {"cubes": len(cubes[type_id]), "pieces": len(objects), "triangles": triangles,
                               "dropped_triangles": dropped, "unbuilt_faces": unbuilt}
            print(f"{type_id}: {len(objects)} pieces for {len(cubes[type_id])} cubes, {triangles} triangles, "
                  f"{dropped} triangles dropped, {unbuilt} faces unbuilt")
            entries[type_id] = self._layout_entry(type_id, cubes[type_id], origin, anchors[type_id],
                                                  occupancy[type_id])
        cutter.remove()
        for stale in sorted(self.models_dir.glob("*.glb")):
            if stale.name not in written:
                stale.unlink()
                print(f"removed {stale.name}, which this build did not write")
        for orphan in sorted(self.models_dir.glob("*.glb.import")):
            if orphan.name[:-len(".import")] not in written:
                orphan.unlink()
                print(f"removed {orphan.name}, whose glb this build did not write")

        # 5. The layout and the .blend.
        layout = {"name": self.name, "cell_size": CELL, "types": entries, "design": self.design}
        self.layout_path.parent.mkdir(parents=True, exist_ok=True)
        self.layout_path.write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8", newline="\n")
        print(f"wrote {self.layout_path}")
        self._save_blend(layout, body_types, core)
        return report

    def _place_core(self, core):
        """Adds the core's placement to the design, on the lowest core cell facing
        -z, unless the base script placed it, and checks that it covers exactly
        the core cells."""
        if not core:
            raise ValueError("a base needs its core cells")
        placed = [entry for entry in self.design if entry["type"] == "core"]
        if len(placed) > 1:
            raise ValueError(f"the core is placed {len(placed)} times: {placed}")
        if placed:
            entry = placed[0]
        else:
            entry = {"type": "core", "cell": [min(c[i] for c in core) for i in range(3)], "facing": list(FORWARD)}
            self.design.append(entry)
        cells = sorted(place_cell(entry, cube) for cube in core_cubes())
        if cells != core:
            raise ValueError(f"the core placed at {entry['cell']} facing {entry['facing']} covers {cells}, "
                             f"not the core cells {core}")

    def _placed_volumes(self, origins):
        """Every keep-clear volume in its type's module space, with each of the
        type's placements, as (volume, placement)."""
        placed = []
        for volume in self.keep_clear:
            shift = Vector(origins[volume["module"]]) * CELL
            local = {**volume, "center": volume["center"] - shift}
            placed.extend((local, entry) for entry in self.design if entry["type"] == volume["module"])
        return placed

    def _in_keep_clear(self, type_id, anchor, origin, volumes):
        """True when a generated anchor's p or seat, at any placement of its
        type, lies in a keep-clear volume at any placement of that volume's."""
        p = Vector(anchor["p"]) - Vector(origin) * CELL
        seat = p + sum((Vector(f) for f in anchor["faces"]), Vector()) * anchor["offset"]
        for entry in (e for e in self.design if e["type"] == type_id):
            for point in (place_point(entry, p), place_point(entry, seat)):
                if any(inside_keep_clear(volume, unplace_point(owner, point)) for volume, owner in volumes):
                    return True
        return False

    def _check_types(self, build_order, body_types):
        known = set(build_order)
        for type_id in build_order:
            if not part_objects(type_id):
                raise ValueError(f"{type_id} has no parts")
        modules = {obj["module"] for obj in bpy.data.objects if "module" in obj}
        declared = ({e["module"] for e in self.ports + self.hangers + self.keep_clear} | set(self.pivots)
                    | set(body_types) | modules | set(self._occupancy_count))
        if declared - known:
            raise ValueError(f"types missing from the build order: {sorted(declared - known)}")
        parents = {pivot["parent"] for pivot in self.pivots.values() if pivot["parent"] is not None}
        if parents - known:
            raise ValueError(f"pivot parents missing from the build order: {sorted(parents - known)}")
        placed = {entry["type"] for entry in self.design} - {"core"}
        if placed - known:
            raise ValueError(f"types placed in the design but missing from the build order: {sorted(placed - known)}")

    def _layout_entry(self, type_id, cubes, origin, anchors, occupancy):
        shift = Vector(origin) * CELL

        def local_cell(cell):
            return [int(cell[i] - origin[i]) for i in range(3)]

        entry = {"model": f"{self.models_res}/{type_id}.glb", "cubes": [local_cell(c) for c in cubes],
                 "origin": list(origin), "ports": [], "anchors": [], "keep_clear": []}
        for port in (p for p in self.ports if p["module"] == type_id):
            entry["ports"].append({"id": port["id"], "cell": local_cell(port["cell"]), "p": vec(port["p"] - shift),
                                   "n": vec(port["n"]), "u": vec(port["u"])})
        for anchor in anchors:
            cell = local_cell(anchor["cell"])
            offset = None if anchor["offset"] is None else num(anchor["offset"])
            entry["anchors"].append({"id": anchor.get("id") or anchor_id({**anchor, "cell": cell}),
                                     "kind": anchor["kind"], "cell": cell, "faces": [vec(f) for f in anchor["faces"]],
                                     "offset": offset, "p": vec(Vector(anchor["p"]) - shift), "n": vec(anchor["n"]),
                                     "u": vec(anchor["u"])})
        for volume in (v for v in self.keep_clear if v["module"] == type_id):
            item = {"id": volume["id"], "shape": volume["shape"], "center": vec(volume["center"] - shift)}
            if volume["shape"] == "box":
                item["size"] = vec(volume["size"])
            else:
                item.update({"axis": vec(volume["axis"]), "radius": num(volume["radius"]),
                             "half_length": num(volume["half_length"])})
            entry["keep_clear"].append(item)
        if type_id in self.pivots:
            pivot = self.pivots[type_id]
            entry["pivot"] = {"p": vec(pivot["p"] - shift), "axis": vec(pivot["axis"]),
                              "min_deg": num(pivot["min_deg"]), "max_deg": num(pivot["max_deg"])}
            if pivot["parent"] is not None:
                entry["pivot"]["parent"] = pivot["parent"]
        entry["occupancy"] = occupancy
        return entry

    def _occupancy_shapes(self, type_id, shift):
        """A type's occupancy: the hulls of its authored shapes, or of each of
        its proxies when it has none, as module-space corners."""
        authored = bpy.data.collections.get(f"{type_id}_occupancy")
        if authored is not None and authored.objects:
            sources = [(obj["occupancy_id"], obj) for obj in numbered(authored.objects)]
        else:
            proxies = numbered(bpy.data.collections[f"{type_id}_proxy"].objects)
            sources = [(f"proxy_{obj.name.rsplit('.', 1)[1]}", obj) for obj in proxies]
        shapes = []
        names = [shape_id for shape_id, _obj in sources]
        twice = sorted({n for n in names if names.count(n) > 1})
        if twice:
            raise ValueError(f"{type_id}: occupancy shape id {twice} is used twice")
        for shape_id, obj in sources:
            corners = hull_points(godot(obj.matrix_world @ v.co) - shift for v in obj.data.vertices)
            if not 4 <= len(corners) <= OCCUPANCY_POINTS:
                raise ValueError(f"{type_id}: occupancy shape {shape_id} ({obj.name}) has a hull of {len(corners)} "
                                 f"corners; a shape needs 4 to {OCCUPANCY_POINTS}")
            if is_flat(corners):
                raise ValueError(f"{type_id}: occupancy shape {shape_id} ({obj.name}) is flat: its {len(corners)} "
                                 f"corners lie in one plane, and a shape needs volume")
            shapes.append({"id": shape_id, "points": [vec(c) for c in corners]})
        return shapes

    def _save_blend(self, layout, body_types, core):
        """Saves the scene and the build's data, without the window manager,
        which would keep the machine's last file browser folder."""
        try:
            models = os.path.relpath(self.models_dir, self.blend_path.parent)
        except ValueError:
            models = str(self.models_dir)
        data = {"layout": layout, "body_types": list(body_types), "core_cells": [list(c) for c in core],
                "models_dir": Path(models).as_posix()}
        text = bpy.data.texts.new(BUILD_TEXT)
        text.from_string(json.dumps(data, indent=1) + "\n")
        self.blend_path.parent.mkdir(parents=True, exist_ok=True)
        bpy.data.libraries.write(str(self.blend_path), {bpy.context.scene, text}, compress=True)
        print(f"saved {self.blend_path}")


def run_main(main):
    """Runs a script's main. Blender's -P exits 0 after an uncaught exception,
    which lets a `build && verify && import` chain carry on; here the
    traceback is printed and the exit status is 1. A SystemExit passes."""
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.exit(1)
