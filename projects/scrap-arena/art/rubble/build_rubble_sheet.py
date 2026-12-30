"""The rubble look sheet (#86): one 0.5 m cube per material, whole and cut, in
the M2 cel-wasteland look, with the two salvage diamonds beside them.

From projects/scrap-arena/game/:

  blender -b --factory-startup -P ../art/rubble/build_rubble_sheet.py -- <out folder>

It renders <out folder>/rubble-sheet.png. No game code, no new shader: the
materials are the toon material of art/shared/cel_preview.py with the colours
below. Metal and concrete take the albedo of game/data/materials/; wood and
rubber have no game material yet, so their colours are proposed here.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "shared"))
import cel_preview as cel  # noqa: E402
from base_pipeline import run_main  # noqa: E402
from modelling import linear  # noqa: E402

SIDE = 0.5  # PieceType.CELL
HALF = SIDE / 2

cel.PALETTE.update({
    "ground": (0.46, 0.43, 0.38),
    "metal": (0.34, 0.34, 0.35), "metal_dark": (0.19, 0.20, 0.22), "metal_bright": (0.66, 0.68, 0.70),
    "concrete": (0.58, 0.56, 0.52), "concrete_cut": (0.44, 0.41, 0.37), "stone": (0.72, 0.66, 0.55),
    "rebar": (0.45, 0.20, 0.10),
    "wood": (0.50, 0.31, 0.15), "grain": (0.80, 0.60, 0.34), "ring": (0.55, 0.36, 0.18),
    "tyre": (0.21, 0.21, 0.23), "ply": (0.40, 0.36, 0.32), "cord": (0.70, 0.71, 0.72),
})
cel.WEAR.update({"metal": (0.3, 0.45), "metal_dark": (0.45, 0.2), "rebar": (0.5, 0.0)})
cel.METAL.update({"metal": 0.5, "metal_bright": 0.7, "cord": 0.6, "tyre": 0.0, "ply": 0.0, "wood": 0.0,
                  "grain": 0.0, "concrete": 0.0, "concrete_cut": 0.0, "stone": 0.0})


# --- Parts --------------------------------------------------------------------------
# A part is (bmesh, slot, slot of the face a cut leaves on it).

def box(size, at=(0.0, 0.0, 0.0), turn=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    rotation = (Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y")
                @ Matrix.Rotation(turn[0], 4, "X"))
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(at) @ rotation @ Matrix.Diagonal((*size, 1.0)))
    return bm


def tube(p0, p1, radius, segments=8, end=None):
    bm = bmesh.new()
    p0, p1 = Vector(p0), Vector(p1)
    along = p1 - p0
    matrix = Matrix.Translation((p0 + p1) / 2) @ along.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius,
                          radius2=radius if end is None else end, depth=along.length, matrix=matrix)
    return bm


def slice_off(bm, point, normal):
    """Cuts away what lies past a plane and closes the hole. Returns the new
    faces as a bmesh of their own, a hair proud, or None if nothing was cut."""
    normal = Vector(normal).normalized()
    result = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(point),
                                    plane_no=normal, clear_outer=True)
    edges = [e for e in result["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and e.is_valid and e.is_boundary]
    if not edges:
        return None
    faces = bmesh.ops.holes_fill(bm, edges=edges)["faces"]
    if not faces:
        return None
    cap = bmesh.new()
    for face in faces:
        cap.faces.new([cap.verts.new(v.co + normal * 0.002) for v in face.verts])
    bmesh.ops.recalc_face_normals(cap, faces=cap.faces)
    return cap


def chip(parts, random_, count, depth):
    """Knocks corners off the first part, each break showing its cut slot."""
    bm, _slot, inner = parts[0]
    for _ in range(count):
        corner = Vector([random_.choice((-1, 1)) for _ in range(3)])
        corner.z = abs(corner.z) if random_.random() < 0.75 else corner.z
        normal = Vector([c * random_.uniform(0.6, 1.4) for c in corner]).normalized()
        reach = max(v.co.dot(normal) for v in bm.verts)
        cap = slice_off(bm, normal * (reach - random_.uniform(*depth)), normal)
        if cap is not None:
            parts.append((cap, inner, inner))


def concrete(random_):
    parts = [(box((SIDE * 0.96,) * 3), "concrete", "concrete_cut")]
    chip(parts, random_, 6, (0.04, 0.11))
    # Aggregate showing in the breaks.
    for cap, slot, _inner in list(parts[1:]):
        if slot != "concrete_cut":
            continue
        cap.faces.ensure_lookup_table()
        face = max(cap.faces, key=lambda f: f.calc_area())
        face.normal_update()
        centre = face.calc_center_median()
        for _ in range(7):
            vertex = random_.choice([v.co for v in face.verts])
            at = centre.lerp(vertex, random_.uniform(0.0, 0.8))
            stone = bmesh.new()
            bmesh.ops.create_icosphere(stone, subdivisions=1, radius=random_.uniform(0.010, 0.022),
                                       matrix=Matrix.Translation(at))
            parts.append((stone, "stone", "stone"))
    # Reinforcing bars, ribbed and bent, poking out.
    for start, mid, tip in (((-0.12, -0.05, 0.18), (-0.15, -0.07, 0.31), (-0.23, -0.10, 0.35)),
                            ((0.10, 0.08, 0.18), (0.11, 0.09, 0.34), (0.16, 0.12, 0.40)),
                            ((0.18, -0.10, -0.06), (0.31, -0.12, -0.07), (0.35, -0.16, -0.14))):
        for p0, p1 in ((start, mid), (mid, tip)):
            parts.append((tube(p0, p1, 0.012), "rebar", "metal_bright"))
            for i in range(1, 5):
                at = Vector(p0).lerp(Vector(p1), i / 5)
                step = (Vector(p1) - Vector(p0)).normalized() * 0.006
                parts.append((tube(at - step, at + step, 0.017), "rebar", "metal_bright"))
    return parts


def metal(random_):
    """A compacted bale of sheet, section and pipe."""
    parts = [(box((0.36, 0.36, 0.36)), "metal_dark", "metal_bright")]
    # Folded plates on every face.
    for axis in range(3):
        for side in (-1, 1):
            for i in range(3):
                size = [random_.uniform(0.20, 0.34), random_.uniform(0.11, 0.20), 0.022]
                at = [random_.uniform(-0.08, 0.08), (i - 1) * 0.13, side * (HALF - 0.04 + 0.012 * i)]
                turn = [random_.uniform(-0.16, 0.16), random_.uniform(-0.16, 0.16), random_.uniform(-0.4, 0.4)]
                face = {0: Matrix.Rotation(math.pi / 2, 4, "Y"), 1: Matrix.Rotation(math.pi / 2, 4, "X"),
                        2: Matrix.Identity(4)}[axis]
                plate = box(size, at, turn)
                bmesh.ops.transform(plate, matrix=face, verts=plate.verts)
                parts.append((plate, "metal" if (i + axis) % 3 else "metal_dark", "metal_bright"))
                for end in (-1, 1):
                    head = Vector(at) + Vector((end * size[0] * 0.38, 0.0, side * 0.014))
                    bolt = tube(head, head + Vector((0, 0, side * 0.016)), 0.012, 6)
                    bmesh.ops.transform(bolt, matrix=face, verts=bolt.verts)
                    parts.append((bolt, "metal_bright", "metal_bright"))
    # The end of an I section and a pipe, standing out of the bale.
    for size, at in (((0.11, 0.022, 0.20), (-0.08, -0.05, 0.22)), ((0.11, 0.022, 0.20), (-0.08, 0.05, 0.22)),
                     ((0.022, 0.10, 0.20), (-0.08, 0.0, 0.22))):
        parts.append((box(size, at), "metal", "metal_bright"))
    parts.append((tube((0.05, -0.06, 0.10), (0.20, -0.16, 0.30), 0.045, 12), "metal", "metal_bright"))
    parts.append((tube((0.20, -0.16, 0.30), (0.206, -0.164, 0.308), 0.030, 12), "metal_dark", "metal_dark"))
    return parts


def wood(random_):
    """Three courses of broken planks, crossed."""
    parts = []
    height = SIDE / 3
    for course in range(3):
        swing = Matrix.Rotation(math.pi / 2 if course % 2 else 0.0, 4, "Z")
        z = (course - 1) * height
        for i in range(3):
            y = (i - 1) * SIDE / 3
            length = random_.uniform(0.43, 0.52)
            shift = random_.uniform(-0.02, 0.02)
            plank = box((length, SIDE / 3 - 0.014, height - 0.014), (shift, y, z))
            pieces = [(plank, "wood", "grain")]
            # One end snapped at a slant.
            end = random_.choice((-1, 1))
            normal = Vector((end, random_.uniform(-0.5, 0.5), random_.uniform(-0.6, 0.6))).normalized()
            cap = slice_off(plank, Vector((shift + end * (length / 2 - 0.045), y, z)), normal)
            if cap is not None:
                pieces.append((cap, "grain", "grain"))
            for _ in range(3):
                base = Vector((shift + end * (length / 2 - 0.075), y + random_.uniform(-0.05, 0.05),
                               z + random_.uniform(-0.05, 0.05)))
                pieces.append((tube(base, base + Vector((end * random_.uniform(0.07, 0.13), 0, 0)), 0.018, 5, 0.0),
                               "grain", "grain"))
            # Growth rings on the sawn end.
            sawn = shift - end * (length / 2 + 0.002)
            for radius in (0.018, 0.038, 0.058):
                steps = 14
                ring = [Vector((sawn, y + math.cos(a) * radius, z - 0.01 + math.sin(a) * radius))
                        for a in (math.tau * k / steps for k in range(steps + 1))]
                for p0, p1 in zip(ring, ring[1:]):
                    pieces.append((tube(p0, p1, 0.0045, 5), "ring", "ring"))
            nail = Vector((shift + end * length * 0.22, y, z + height / 2 - 0.007))
            pieces.append((tube(nail, nail + Vector((0, 0, 0.012)), 0.010, 6), "metal_dark", "metal_bright"))
            for bm, _slot, _inner in pieces:
                bmesh.ops.transform(bm, matrix=swing, verts=bm.verts)
            parts.extend(pieces)
    return parts


def rubber(random_):
    """Three lengths of cut tyre, stacked: curved carcass, tread blocks and the
    steel cords out of the torn ends."""
    parts = []
    height = SIDE / 3
    for course in range(3):
        z = (course - 1) * height
        swing = Matrix.Rotation(math.pi if course % 2 else 0.0, 4, "Z")
        steps, radius = 6, 0.55
        spread = SIDE / radius
        layer = []
        for k in range(steps):
            a = -spread / 2 + spread * (k + 0.5) / steps
            y = math.cos(a) * radius - radius
            x = math.sin(a) * radius
            chord = radius * spread / steps + 0.004
            layer.append((box((chord, SIDE * 0.80, height - 0.05), (x, y, z), (0, 0, -a)), "tyre", "ply"))
            for offset in (-1, 1):
                along = Vector((math.cos(a), -math.sin(a), 0.0))
                out = Vector((math.sin(a), math.cos(a), 0.0))
                at = Vector((x, y, z + offset * 0.031)) + along * offset * 0.012
                layer.append((box((chord * 0.55, 0.045, 0.045), at + out * (SIDE * 0.40 + 0.012),
                                  (0, offset * 0.35, -a)), "tyre", "ply"))
                layer.append((box((chord * 0.55, 0.045, 0.045), at - out * (SIDE * 0.40 + 0.012),
                                  (0, -offset * 0.35, -a)), "tyre", "ply"))
        for end in (-1, 1):
            for j in range(5):
                base = Vector((end * HALF * 0.92, -0.07 + (j - 2) * 0.07, z + random_.uniform(-0.03, 0.03)))
                tip = base + Vector((end * random_.uniform(0.04, 0.09), random_.uniform(-0.02, 0.02),
                                     random_.uniform(-0.035, 0.035)))
                layer.append((tube(base, tip, 0.0055, 5), "cord", "cord"))
        for bm, _slot, _inner in layer:
            bmesh.ops.transform(bm, matrix=swing, verts=bm.verts)
        parts.extend(layer)
    return parts


def sheet_edges(faces, random_):
    """The edges of crushed sheets across a cut through the bale: dark waves."""
    detail = []
    for face in faces:
        face.normal_update()
        corners = [v.co for v in face.verts]
        centre = face.calc_center_median()
        across = face.normal.cross(Vector((0.0, 0.0, 1.0))).normalized()
        up = across.cross(face.normal).normalized()
        if up.z < 0:
            up.negate()
        low, high = (f((v - centre).dot(up) for v in corners) for f in (min, max))
        left, right = (f((v - centre).dot(across) for v in corners) for f in (min, max))
        rows = int((high - low) / 0.055)
        for row in range(1, rows):
            height = low + (high - low) * row / rows
            points = [centre + across * (left + (right - left) * (0.08 + 0.84 * k / 7))
                      + up * (height + random_.uniform(-0.022, 0.022)) + face.normal * 0.003 for k in range(8)]
            for p0, p1 in zip(points, points[1:]):
                detail.append((tube(p0, p1, 0.0065, 5), "metal_dark"))
    return detail


def section_detail(slot, caps, random_):
    """What a clean cut shows inside: stones in concrete, cord ends in rubber,
    sheet edges in metal."""
    detail = []
    faces = [f for cap in caps for f in cap.faces if f.calc_area() > 0.004]
    if slot == "metal_bright":
        return sheet_edges([f for f in faces if f.calc_area() > 0.02], random_)
    for face in faces:
        face.normal_update()
        centre = face.calc_center_median()
        for _ in range(int(face.calc_area() * (260 if slot == "concrete_cut" else 500))):
            a, b_ = random_.sample([v.co for v in face.verts], 2)
            at = centre.lerp(a.lerp(b_, random_.random()), random_.uniform(0.0, 0.85))
            bm = bmesh.new()
            radius = random_.uniform(0.008, 0.02) if slot == "concrete_cut" else 0.0055
            bmesh.ops.create_icosphere(bm, subdivisions=1, radius=radius, matrix=Matrix.Translation(at))
            detail.append((bm, "stone" if slot == "concrete_cut" else "cord"))
    return detail


# --- The sheet ------------------------------------------------------------------------

MATERIALS = (("METAL", metal), ("CONCRETE", concrete), ("WOOD", wood), ("RUBBER", rubber))
YAW = math.radians(34)
COLUMN, ROW = 1.15, 1.35
LIFT = 2.0  # the ground, raised clear of the toon material's low-down dirt


def place(scene, name, bm, slot, matrix):
    bmesh.ops.transform(bm, matrix=matrix, verts=bm.verts)
    obj = cel.add_object(scene, name, bm)
    obj["slot"] = slot
    return obj


def cube(scene, name, build, at, cut, seed):
    random_ = random.Random(seed)
    parts = build(random_)
    objects = []
    matrix = Matrix.Translation(at) @ Matrix.Rotation(YAW, 4, "Z")
    detail = []
    if cut:
        # One plane through the whole cube, facing the eye.
        normal = Matrix.Rotation(-YAW, 3, "Z") @ Vector((0.25, -1.0, 0.45)).normalized()
        caps = {}
        kept = []
        for bm, slot, inner in parts:
            cap = slice_off(bm, normal * -0.02, normal)
            if bm.faces:
                kept.append((bm, slot, inner))
            if cap is not None:
                kept.append((cap, inner, inner))
                caps.setdefault(inner, []).append(cap)
        parts = kept
        for inner in ("concrete_cut", "ply", "metal_bright"):
            detail += section_detail(inner, caps.get(inner, []), random_)
    low = min(v.co.z for bm, _s, _i in parts for v in bm.verts)
    matrix = Matrix.Translation((0, 0, -low)) @ matrix
    for index, (bm, slot, _inner) in enumerate(parts):
        objects.append(place(scene, f"{name}_{index}_{slot}", bm, slot, matrix))
    for index, (bm, slot) in enumerate(detail):
        objects.append(place(scene, f"{name}_cut{index}_{slot}", bm, slot, matrix))
    return objects


def label(scene, text, at, size, rotation, material):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    obj = bpy.data.objects.new(text, curve)
    obj.location, obj.rotation_euler = at, rotation
    obj.data.materials.append(material)
    obj.visible_shadow = False
    scene.collection.objects.link(obj)


def diamond(scene, at, colour, scale):
    """salvage_marker.gd's two square pyramids base to base, in its colour."""
    bm = bmesh.new()
    for side in (1, -1):
        bmesh.ops.create_cone(bm, cap_ends=False, segments=4, radius1=0.32 * scale, radius2=0.0,
                              depth=0.4 * scale,
                              matrix=Matrix.Translation((0, 0, side * 0.2 * scale))
                              @ Matrix.Rotation(0.0 if side > 0 else math.pi, 4, "X"))
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at), verts=bm.verts)
    material = cel.flat(f"marker_{colour[0]}_{colour[1]}", linear(colour))
    cel.add_object(scene, "marker", bm, material)


def build_sheet(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    ground = cel.setting(scene)
    ground.location.z = LIFT
    sun = scene.objects["sun"]
    sun.rotation_euler = Vector((-0.6, -0.75, 1.1)).to_track_quat("Z", "Y").to_euler()
    sun.data.energy = 1.6
    objects = []
    elevation = math.radians(30)
    rotation = (math.pi / 2 - elevation, 0.0, 0.0)
    towards_eye = Vector((0.0, -math.cos(elevation), math.sin(elevation)))
    up = Vector((0.0, math.sin(elevation), math.cos(elevation)))
    ink = cel.flat("sheet_ink", linear((0.07, 0.04, 0.03)))
    for column, (name, build) in enumerate(MATERIALS):
        x = (column - 1.5) * COLUMN
        for row, cut in enumerate((True, False)):
            y = ROW / 2 if row == 0 else -ROW / 2
            objects += cube(scene, f"{name}_{row}", build, (x, y, LIFT), cut, 8600 + column)
        label(scene, name, Vector((x, -ROW / 2 - 0.62, LIFT + 0.02)), 0.17, rotation, ink)
    left = -2.0 * COLUMN - 0.18
    label(scene, "CUT", Vector((left, ROW / 2, LIFT + 0.2)), 0.14, rotation, ink)
    label(scene, "WHOLE", Vector((left, -ROW / 2, LIFT + 0.2)), 0.14, rotation, ink)
    # The salvage markers, for the colour rule.
    right = 2.0 * COLUMN + 0.55
    for colour, scale, y, text in (((0.3, 1.0, 0.55), 0.75, ROW / 2, "GREEN\nmodule to salvage"),
                                   ((1.0, 0.85, 0.25), 0.5, -ROW / 2, "YELLOW\nscrap only")):
        diamond(scene, Vector((right, y, LIFT + 0.55)), colour, scale)
        label(scene, text, Vector((right, y, LIFT + 0.16)), 0.11, rotation, ink)
    label(scene, "RUBBLE: no diamond, the colour is the kind", Vector((0.0, ROW / 2 + 0.55, LIFT + 0.75)),
          0.19, rotation, ink)

    cam = cel.camera(scene)
    cam.data.type = "ORTHO"
    centre = Vector((0.2, 0.0, LIFT + 0.3))
    cam.location = centre + towards_eye * 12.0
    cam.rotation_euler = rotation
    cam.data.ortho_scale = 4 * COLUMN + 1.75
    cam.location += up * 0.02
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x, scene.render.resolution_y = 2000, 1125
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    cel.dress(objects, 14.0)
    ground.data.materials.append(cel.toon("ground", 80, 14.0))
    out.mkdir(parents=True, exist_ok=True)
    cel.render(scene, out / "rubble-sheet.png")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) != 1:
        print("usage: blender -b --factory-startup -P build_rubble_sheet.py -- <out folder>")
        sys.exit(2)
    build_sheet(Path(args[0]).resolve())
    sys.exit(0)


if __name__ == "__main__":
    run_main(main)
