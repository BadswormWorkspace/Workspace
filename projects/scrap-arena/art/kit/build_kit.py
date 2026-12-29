"""Build the Scrap Arena building kit in Blender, cut each piece into fragments and cubes and export it.

Run from projects/scrap-arena/game, as the M2 plan does:
  blender -b --factory-startup -P ../art/kit/build_kit.py
Options after `--`:
  --preview=<file.png>  render the whole pieces, laid out in a grid, and stop
                        before cutting;
  --only=<id,id,...>    model, cut and export only those pieces.

This script is the source of the kit, on the pattern of art/tank/build_tank.py,
and it takes its shapes and materials from art/shared/modelling.py. It models
every piece from code, with bevels and detail, and saves the editable scene to
art/kit/kit.blend, each piece in its own collection under an empty that lays
the kit out in a grid. Then, for each piece:
  - the whole piece is exported to game/data/models/kit/<piece>.glb, as one
    mesh named after it, centred on its box;
  - the piece is cut in advance into fragments by planes, with no fracture at
    run time: its box is split again and again by slightly tilted planes into
    convex cells, and each cell is intersected with the piece (an exact
    boolean), the cut faces taking the piece's main material. Some pieces cut
    one of their first cells on into small crumbs. The fragments are exported
    to game/data/models/kit/<piece>_fragments.glb as meshes frag_0, frag_1...,
    each centred on itself and placed where it lies in the piece;
  - the piece is cut into 0.5 m cubes, as art/vehicle/build_vehicle.py cuts
    the vehicle: each cell of its box is intersected with the parts of the
    piece near it (an exact boolean), the cut faces taking a dark material
    named cut. A cell is a cube when the piece fills at least MIN_CUBE_VOLUME
    of it; smaller scraps, and what reaches past the box, join the nearest
    cube. The piece is cut triangulated as its export is, and every corner of
    a face of the model keeps the whole model's shading normal at its point,
    interpolated in the triangle it lies in, so the cubes shade as the whole
    piece does across the cells' cuts; the cut faces are flat. The cubes are
    exported to game/data/models/kit/<piece>_cubes.glb as meshes cell_i_j_k, each centred on its cell and placed there. Cell
    (i, j, k) spans -size / 2 + (i, j, k) * 0.5 to
    -size / 2 + (i + 1, j + 1, k + 1) * 0.5 in Godot's axes, so its indices
    and its name are Godot's, as the game reads them.

The pieces are the kit of the M2 design: walls (plain brick, brick with a
window, precast concrete), floor slabs, concrete pillars, steel beams and
columns, stairs, corrugated roofs, railings, fence panels, light poles,
concrete barriers, containers and storage tanks. The two landmarks, the
catwalk and the water tower, are modelled whole in their own collections and
divided into pieces: the catwalk's deck and its legs (the railings are kit
railings), and the water tower's legs, tank and roof.

Every size is on the 0.5 m grid, and the game's PieceType gives the same size
(data/structures/<piece>.tres). Materials are named after the surfaces the
game draws them with (concrete, brick, steel, glass, and cut for the cubes'
cut faces); the first material of each piece is its main surface, which the
game paints in a district colour where it asks to. A model may reach past its
box where the box is only what robots and shots meet: the light pole's arm and
head, the stairs' handrails. The storage tank's shell, the water tower's tank
and its roof cone are plates round an empty inside, so their cubes are their
walls, not solid drums.

Coordinates in this file are Godot's: x right, y up, -z forward, in metres.
"""

import math
import random
import sys
import time
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, geometry
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "shared"))
from modelling import (  # noqa: E402
    Builder, b, bm_box, bm_box_between, bm_cylinder, bm_prism, bm_tube, bolts, godot, make_material)

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
MODELS = PROJECT / "game" / "data" / "models" / "kit"
BLEND = HERE / "kit.blend"
# A fragment's cell must be smaller than this, in metres, to count as a crumb.
CRUMB = 0.9
# Fragments smaller than this are joined to their nearest neighbour.
SLIVER = 0.12
# The cells start from the model's bounds grown by this, so no face of the
# model lies on a cutting face.
CUT_MARGIN = 0.05
# A cube's edge, in metres.
CELL = 0.5
# A cell is a cube when the piece fills at least this much of it, in cubic
# metres.
MIN_CUBE_VOLUME = 0.001
# A cube's cutting box is this much larger than its cell, so that no face of
# the model lies exactly on a cutting face, as the vehicle's is. A part is cut
# in a cell only where it reaches into it by more than this; the neighbour's
# grown box takes the rest.
CUT_GROW = 1e-4
# The rays a point is tested inside a part by, in Blender coordinates, skewed
# so that none runs along the kit's edges.
INSIDE_RAYS = (Vector((0.31, 0.83, 0.46)).normalized(), Vector((-0.67, 0.22, 0.71)).normalized(),
               Vector((0.54, -0.61, -0.58)).normalized())
# A cube's corner is looked up in the whole model this far into its face
# from the corner, in metres, so the face it lies in is found and not a
# neighbour across an edge.
NORMAL_NUDGE = 1e-3
# How far from a cube's corner, so nudged, the whole model's face it lies in
# may be, in metres.
NORMAL_REACH = 2e-3
# A face of the whole model is the one a cube's face lies in only when their
# normals are this close (the cosine of the angle between them): closer than
# two sides of the tanks' 32-sided shells.
COPLANAR = 0.995
# The thickness of the water tower's steel plates (its tank and its roof), in
# metres. The storage tank's shell is as thick but keeps its own literal.
PLATE = 0.03
# The colours the materials preview with in Blender, as the game's surfaces;
# cut is the cubes' cut faces.
SURFACES = {
    "concrete": ((0.58, 0.56, 0.52), 0.0, 0.85),
    "brick": ((0.55, 0.27, 0.18), 0.0, 0.9),
    "steel": ((0.34, 0.34, 0.35), 0.6, 0.45),
    "glass": ((0.12, 0.20, 0.24), 0.2, 0.1),
    "cut": ((0.16, 0.14, 0.12), 0.0, 0.9),
}


# --- Small shapes ----------------------------------------------------------------

def box(p, q, bm=None):
    """A box between two Godot corners given in any order."""
    return bm_box(tuple(min(p[i], q[i]) for i in range(3)), tuple(max(p[i], q[i]) for i in range(3)), bm)


def half(size):
    return size[0] / 2, size[1] / 2, size[2] / 2


def bm_ring(bm, y0, y1, inner, outer, segments=32):
    """A flat ring round the y axis between two radii and two heights."""
    profile = [(inner, y0), (outer, y0), (outer, y1), (inner, y1)]
    rings = []
    for k in range(segments):
        t = 2 * math.pi * k / segments
        rings.append([bm.verts.new(b(r * math.cos(t), y, r * math.sin(t))) for r, y in profile])
    faces = []
    for k in range(segments):
        a, c = rings[k], rings[(k + 1) % segments]
        for i in range(4):
            j = (i + 1) % 4
            faces.append(bm.faces.new([a[i], a[j], c[j], c[i]]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def bm_lathe(bm, profile, segments=32):
    """A closed shell turned round the y axis from a profile of (radius, y)
    corners in order, the last joined to the first. A corner on the axis (radius
    exactly 0) has no points of its own: the flat cap between it and the next
    corner is one face. A negative radius is an error. Sloping and upright sides
    are smooth, level rims and caps flat, as a cylinder's are."""
    rings = []
    for radius, y in profile:
        if radius < 0.0:
            raise ValueError("a lathe profile's radius must not be negative (%s at y %s)" % (radius, y))
        if radius > 0.0:
            rings.append([bm.verts.new(b(radius * math.cos(t), y, radius * math.sin(t)))
                          for t in (2 * math.pi * k / segments for k in range(segments))])
        else:
            rings.append(None)
    faces = []
    for i, (_, y0) in enumerate(profile):
        j = (i + 1) % len(profile)
        y1 = profile[j][1]
        if rings[i] is None and rings[j] is None:
            continue
        if rings[i] is None or rings[j] is None:
            if y0 != y1:
                raise ValueError("a cap on the axis must be level")
            faces.append(bm.faces.new(rings[j] if rings[i] is None else rings[i]))
            faces[-1].smooth = False
            continue
        for k in range(segments):
            n = (k + 1) % segments
            faces.append(bm.faces.new([rings[i][k], rings[j][k], rings[j][n], rings[i][n]]))
            faces[-1].smooth = y0 != y1
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return bm


def bm_cone_plate(bm, y0, y1, radius0, radius1, thickness, segments=32):
    """A cone, or its frustum, of plate between two heights: its outside is the
    solid cone's, from radius0 at y0 to radius1 at y1, its plate `thickness`
    thick across the slope, with level cuts at both heights. It is closed at y0
    by a floor of the same thickness and open at y1."""
    # Across the slope a plate is thinner than it is wide at a level cut: the
    # inner surface lies this much nearer the axis at a given height.
    inset = thickness * math.hypot(radius1 - radius0, y1 - y0) / (y1 - y0)
    floor = y0 + thickness
    inner = radius0 - inset + (radius1 - radius0) * thickness / (y1 - y0)
    return bm_lathe(bm, [(0.0, y0), (radius0, y0), (radius1, y1), (radius1 - inset, y1), (inner, floor),
                         (0.0, floor)], segments)


def h_column(bm, x, z, y0, y1, width, flanges_across="x"):
    """An H section standing from y0 to y1, its flanges across x or across z."""
    w = width / 2
    t = 0.035
    if flanges_across == "x":
        for s in (-1, 1):
            box((x - w, y0, z + s * (w - t)), (x + w, y1, z + s * w), bm)
        box((x - 0.015, y0, z - w + t), (x + 0.015, y1, z + w - t), bm)
    else:
        for s in (-1, 1):
            box((x + s * (w - t), y0, z - w), (x + s * w, y1, z + w), bm)
        box((x - w + t, y0, z - 0.015), (x + w - t, y1, z + 0.015), bm)
    return bm


def corrugated(bm, axis, start, end, along, low, high, period, thickness):
    """A corrugated sheet extruded along an axis (a bm_prism profile): its
    profile runs from along[0] to along[1] on the first profile axis, its
    ridges at `high` and its valleys at `low` on the second, `thickness` thick
    below them."""
    count = max(round((along[1] - along[0]) / period), 1)
    step = (along[1] - along[0]) / count
    top = []
    for k in range(count):
        a0 = along[0] + k * step
        top += [(a0, low), (a0 + step * 0.32, low), (a0 + step * 0.45, high), (a0 + step * 0.87, high)]
    top.append((along[1], low))
    bottom = [(a, c - thickness) for a, c in reversed(top)]
    return bm_prism(top + bottom, axis, start, end, bm=bm)


# --- The kit's pieces --------------------------------------------------------------

def build_concrete_pillar(s, piece, size):
    hx, hy, hz = half(size)
    plinth_top = -hy + 0.25
    capital_bottom = hy - 0.25
    s.part(piece, "plinth", box((-hx, -hy, -hz), (hx, plinth_top, hz)), "concrete", bevel=0.03)
    s.part(piece, "capital", box((-hx, capital_bottom, -hz), (hx, hy, hz)), "concrete", bevel=0.03)
    # The shaft is cast in three lifts; their bevelled edges meet in grooves.
    w = 0.42
    step = (capital_bottom - plinth_top) / 3
    for i in range(3):
        y0 = plinth_top + i * step
        s.part(piece, f"lift{i}", box((-w, y0, -w), (w, y0 + step, w)), "concrete", bevel=0.04)
    # Steel seats for beams, bolted to the front and back faces under the capital.
    bm = bmesh.new()
    for side in (-1, 1):
        face = side * w
        box((-0.2, capital_bottom - 0.4, face), (0.2, capital_bottom - 0.04, face + side * 0.025), bm)
        box((-0.2, capital_bottom - 0.06, face), (0.2, capital_bottom, face + side * 0.07), bm)
        bolts(bm, [(x, y, face + side * 0.035) for x in (-0.13, 0.13) for y in (capital_bottom - 0.32, capital_bottom - 0.16)],
              "z", radius=0.022, length=0.025)
    s.part(piece, "seats", bm, "steel", bevel=0.004)
    # Formwork tie holes in rows, as dark steel plugs.
    bm = bmesh.new()
    for i in range(3):
        y = plinth_top + step * (i + 0.5)
        for side in (-1, 1):
            bolts(bm, [(x, y, side * (w + 0.004)) for x in (-0.22, 0.22)], "z", radius=0.025, length=0.012, segments=8)
    s.part(piece, "ties", bm, "steel")


def build_floor_slab(s, piece, size):
    hx, hy, hz = half(size)
    deck_bottom = hy - 0.3
    # The deck in four bays; their bevelled edges meet in joints on top.
    for i in (-1, 1):
        for j in (-1, 1):
            s.part(piece, f"deck{i}{j}", box((0.0, deck_bottom, 0.0), (i * hx, hy, j * hz)), "concrete", bevel=0.03)
    edge = 0.4
    bm = bmesh.new()
    for side in (-1, 1):
        box((-hx, -hy, side * (hz - edge)), (hx, deck_bottom, side * hz), bm)
        box((side * (hx - edge), -hy, -hz + edge), (side * hx, deck_bottom, hz - edge), bm)
    s.part(piece, "edge_beams", bm, "concrete", bevel=0.025)
    bm = bmesh.new()
    box((-hx + edge, -hy + 0.1, -0.15), (hx - edge, deck_bottom, 0.15), bm)
    box((-0.15, -hy + 0.1, -hz + edge), (0.15, deck_bottom, hz - edge), bm)
    s.part(piece, "ribs", bm, "concrete", bevel=0.02)
    # Lifting anchors cast into the top, flush, as steel discs.
    bm = bmesh.new()
    bolts(bm, [(x, hy + 0.004, z) for x in (-2.5, 2.5) for z in (-2.5, 2.5)], "y", radius=0.06, length=0.012, segments=10)
    s.part(piece, "anchors", bm, "steel")


def wall_courses(s, piece, size, opening=None):
    """A brick wall on a concrete plinth under a concrete coping, the brick set
    back from both, with a soldier course above the plinth; opening is the
    (x0, x1, y0, y1) of a window, if any."""
    hx, hy, hz = half(size)
    plinth_top = -hy + 0.4
    coping_bottom = hy - 0.2
    band_top = plinth_top + 0.22
    face = hz - 0.04
    s.part(piece, "plinth", box((-hx, -hy, -hz), (hx, plinth_top, hz)), "concrete", bevel=0.03)
    s.part(piece, "coping", box((-hx, coping_bottom, -hz), (hx, hy, hz)), "concrete", bevel=0.03)
    s.part(piece, "band", box((-hx, plinth_top, -face - 0.02), (hx, band_top, face + 0.02)), "brick", bevel=0.012)
    bm = bmesh.new()
    if opening is None:
        box((-hx, band_top, -face), (hx, coping_bottom, face), bm)
    else:
        x0, x1, y0, y1 = opening
        box((-hx, band_top, -face), (x0, coping_bottom, face), bm)
        box((x1, band_top, -face), (hx, coping_bottom, face), bm)
        box((x0, band_top, -face), (x1, y0, face), bm)
        box((x0, y1, -face), (x1, coping_bottom, face), bm)
    s.part(piece, "brick", bm, "brick", bevel=0.01)
    return plinth_top, coping_bottom, face


def build_brick_wall(s, piece, size):
    hx, hy, hz = half(size)
    _plinth, coping_bottom, face = wall_courses(s, piece, size)
    # A steel louvre vent high on the outer (+z) face.
    bm = bmesh.new()
    y0, y1 = coping_bottom - 0.62, coping_bottom - 0.24
    x0, x1 = 0.55, 1.1
    for x in (x0, x1 - 0.04):
        box((x, y0, face), (x + 0.04, y1, face + 0.04), bm)
    for y in (y0, y1 - 0.04):
        box((x0, y, face), (x1, y + 0.04, face + 0.04), bm)
    for k in range(4):
        y = y0 + 0.07 + k * 0.075
        bm_box_between(bm, (x0 + 0.04, y, face + 0.005), (x1 - 0.04, y, face + 0.005), 0.012, 0.06, up=(0.0, 0.0, 1.0))
    s.part(piece, "vent", bm, "steel", bevel=0.004)
    # Wall ties showing as small steel plates on the inner face.
    bm = bmesh.new()
    bolts(bm, [(x, y, -face - 0.004) for x in (-1.3, 0.0, 1.3) for y in (-0.6, 0.9)], "z", radius=0.05, length=0.012, segments=4)
    s.part(piece, "ties", bm, "steel")


def build_window_wall(s, piece, size):
    hx, hy, hz = half(size)
    opening = (-1.2, 1.2, -0.45, 1.35)
    x0, x1, y0, y1 = opening
    _plinth, _coping, face = wall_courses(s, piece, size, opening)
    bm = bmesh.new()
    box((x0 - 0.15, y0 - 0.12, -hz), (x1 + 0.15, y0, hz), bm)
    s.part(piece, "sill", bm, "concrete", bevel=0.015)
    s.part(piece, "lintel", box((x0 - 0.25, y1, -face - 0.01), (x1 + 0.25, y1 + 0.25, face + 0.01)), "concrete", bevel=0.015)
    # A steel frame set towards the outer face, six panes.
    bm = bmesh.new()
    fz0, fz1 = 0.02, 0.09
    bar = 0.07
    box((x0, y0, fz0), (x0 + bar, y1, fz1), bm)
    box((x1 - bar, y0, fz0), (x1, y1, fz1), bm)
    box((x0, y0, fz0), (x1, y0 + bar, fz1), bm)
    box((x0, y1 - bar, fz0), (x1, y1, fz1), bm)
    for x in (-0.4, 0.4):
        box((x - 0.025, y0, fz0 + 0.01), (x + 0.025, y1, fz1 - 0.01), bm)
    middle = (y0 + y1) / 2 + 0.1
    box((x0, middle - 0.025, fz0 + 0.01), (x1, middle + 0.025, fz1 - 0.01), bm)
    s.part(piece, "frame", bm, "steel", bevel=0.006)
    s.part(piece, "glass", box((x0 + bar, y0 + bar, 0.048), (x1 - bar, y1 - bar, 0.058)), "glass")


def build_concrete_wall(s, piece, size):
    hx, hy, hz = half(size)
    core = hz - 0.06
    s.part(piece, "core", box((-hx, -hy, -core), (hx, hy, core)), "concrete", bevel=0.02)
    # A raised frame on both faces, round two recessed fields.
    bm = bmesh.new()
    rim = 0.22
    for side in (-1, 1):
        z0, z1 = side * core, side * hz
        box((-hx, -hy, z0), (hx, -hy + rim, z1), bm)
        box((-hx, hy - rim, z0), (hx, hy, z1), bm)
        box((-hx, -hy + rim, z0), (-hx + rim, hy - rim, z1), bm)
        box((hx - rim, -hy + rim, z0), (hx, hy - rim, z1), bm)
        box((-hx + rim, -0.1, z0), (hx - rim, 0.1, z1), bm)
    s.part(piece, "frame", bm, "concrete", bevel=0.015)
    # Lifting sockets on the top edge and fixing plates near the corners.
    bm = bmesh.new()
    bolts(bm, [(x, hy + 0.003, 0.0) for x in (-1.2, 1.2)], "y", radius=0.05, length=0.01, segments=8)
    bolts(bm, [(x, y, side * (hz + 0.004)) for x in (-hx + 0.11, hx - 0.11) for y in (-hy + 0.11, hy - 0.11)
               for side in (-1, 1)], "z", radius=0.045, length=0.01, segments=4)
    s.part(piece, "fixings", bm, "steel")


def build_steel_beam(s, piece, size):
    hx, hy, hz = half(size)
    bm = bmesh.new()
    flange = 0.2
    box((-flange, hy - 0.04, -hz), (flange, hy, hz), bm)
    box((-flange, -hy, -hz), (flange, -hy + 0.04, hz), bm)
    box((-0.015, -hy + 0.04, -hz), (0.015, hy - 0.04, hz), bm)
    s.part(piece, "section", bm, "steel", bevel=0.005)
    bm = bmesh.new()
    for z in (-hz + 1.0, -hz / 2, 0.0, hz / 2, hz - 1.0):
        for side in (-1, 1):
            box((side * 0.015, -hy + 0.04, z - 0.01), (side * (flange - 0.01), hy - 0.04, z + 0.01), bm)
    for side in (-1, 1):
        box((-0.22, -hy, side * (hz - 0.025)), (0.22, hy, side * hz), bm)
        bolts(bm, [(x, y, side * (hz - 0.035)) for x in (-0.12, 0.12) for y in (-0.13, 0.13)], "z", length=0.02)
    s.part(piece, "plates", bm, "steel", bevel=0.003)


def build_steel_column(s, piece, size):
    hx, hy, hz = half(size)
    bm = bmesh.new()
    h_column(bm, 0.0, 0.0, -hy + 0.04, hy - 0.04, 0.42)
    s.part(piece, "section", bm, "steel", bevel=0.005)
    bm = bmesh.new()
    for y0 in (-hy, hy - 0.04):
        box((-hx, y0, -hz), (hx, y0 + 0.04, hz), bm)
    bolts(bm, [(x, -hy + 0.055, z) for x in (-0.18, 0.18) for z in (-0.18, 0.18)], "y", radius=0.025, length=0.035)
    for y in (-hy / 3, hy / 3):
        for side in (-1, 1):
            box((side * 0.015, y - 0.01, -0.175), (side * 0.2, y + 0.01, 0.175), bm)
    s.part(piece, "plates", bm, "steel", bevel=0.003)


def build_stairs(s, piece, size):
    """A steel flight rising towards -z to a landing level with the box's top."""
    hx, hy, hz = half(size)
    landing_z = -hz + 1.0
    top = hy - 0.1
    steps = 18
    rise = (top - (-hy)) / (steps + 1)
    run = (hz - landing_z) / (steps + 1)
    bm = bmesh.new()
    for side in (-1, 1):
        x = side * (hx - 0.05)
        bm_box_between(bm, (x, -hy + 0.16, hz - 0.02), (x, top - 0.12, landing_z), 0.05, 0.3)
    s.part(piece, "stringers", bm, "steel", bevel=0.005)
    bm = bmesh.new()
    for i in range(1, steps + 1):
        y = -hy + i * rise
        z = hz - i * run
        box((-hx + 0.08, y - 0.04, z - run * 0.95), (hx - 0.08, y, z + 0.02), bm)
    s.part(piece, "treads", bm, "steel", bevel=0.006)
    bm = bmesh.new()
    box((-hx, top, -hz), (hx, hy, landing_z), bm)
    box((-hx, top - 0.16, -hz), (hx, top, -hz + 0.08), bm)
    box((-hx, top - 0.16, landing_z - 0.08), (hx, top, landing_z), bm)
    for side in (-1, 1):
        box((side * (hx - 0.1), -hy, -hz + 0.02), (side * (hx - 0.02), top - 0.16, -hz + 0.1), bm)
        box((side * (hx - 0.14), -hy, -hz), (side * hx, -hy + 0.03, -hz + 0.14), bm)
    s.part(piece, "landing", bm, "steel", bevel=0.006)
    # Handrails on both sides of the flight and round the landing.
    bm = bmesh.new()
    for side in (-1, 1):
        x = side * (hx - 0.03)
        for i in range(0, steps + 1, 4):
            y = -hy + max(i, 1) * rise
            z = hz - max(i, 1) * run - run * 0.4
            bm_tube(bm, (x, y, z), (x, y + 1.0, z), 0.022, segments=8)
        bm_tube(bm, (x, -hy + rise + 1.0, hz - run * 1.4), (x, top + 1.0, landing_z), 0.028, segments=8)
        bm_tube(bm, (x, top + 1.0, landing_z), (x, top + 1.0, -hz + 0.03), 0.028, segments=8)
        bm_tube(bm, (x, top, -hz + 0.03), (x, top + 1.0, -hz + 0.03), 0.022, segments=8)
    bm_tube(bm, (-hx + 0.03, top + 1.0, -hz + 0.03), (hx - 0.03, top + 1.0, -hz + 0.03), 0.028, segments=8)
    s.part(piece, "handrails", bm, "steel")


def build_corrugated_roof(s, piece, size):
    """A corrugated steel sheet, its ridges along z, on three purlins along x;
    it spans its width from one beam to another."""
    hx, hy, hz = half(size)
    amp = 0.06
    thickness = 0.015
    low = hy - amp
    bm = bmesh.new()
    corrugated(bm, "z", -hz + 0.02, hz - 0.02, (-hx, hx), low, hy, 0.3, thickness)
    s.part(piece, "sheet", bm, "steel")
    bm = bmesh.new()
    sheet_bottom = low - thickness
    for z in (-hz + 0.5, 0.0, hz - 0.5):
        box((-hx, -hy + 0.02, z - 0.01), (hx, sheet_bottom - 0.02, z + 0.01), bm)
        box((-hx, sheet_bottom - 0.02, z - 0.01), (hx, sheet_bottom, z + 0.08), bm)
        box((-hx, -hy, z - 0.08), (hx, -hy + 0.02, z + 0.01), bm)
    for side in (-1, 1):
        box((-hx, sheet_bottom - 0.08, side * (hz - 0.02)), (hx, hy, side * hz), bm)
    s.part(piece, "purlins", bm, "steel", bevel=0.003)
    bm = bmesh.new()
    count = round(2 * hx / 0.3)
    step = 2 * hx / count
    for k in range(0, count, 2):
        x = -hx + (k + 0.66) * step
        bolts(bm, [(x, hy + 0.008, z) for z in (-hz + 0.5, 0.0, hz - 0.5)], "y", radius=0.02, length=0.016)
    s.part(piece, "fixings", bm, "steel")


def build_railing(s, piece, size):
    hx, hy, hz = half(size)
    bm = bmesh.new()
    top = hy - 0.04
    for z in (-hz + 0.1, -hz / 3, hz / 3, hz - 0.1):
        box((-0.025, -hy + 0.012, z - 0.025), (0.025, top, z + 0.025), bm)
        box((-0.07, -hy, z - 0.07), (0.07, -hy + 0.012, z + 0.07), bm)
    box((-0.006, -hy + 0.012, -hz), (0.006, -hy + 0.14, hz), bm)
    s.part(piece, "posts", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    bm_tube(bm, (0.0, top, -hz), (0.0, top, hz), 0.03, segments=10)
    bm_tube(bm, (0.0, 0.0, -hz), (0.0, 0.0, hz), 0.02, segments=8)
    s.part(piece, "rails", bm, "steel")


def build_fence_panel(s, piece, size):
    """A palisade panel between two posts on concrete feet."""
    hx, hy, hz = half(size)
    foot = -hy + 0.18
    bm = bmesh.new()
    for side in (-1, 1):
        box((-0.2, -hy, side * (hz - 0.45)), (0.2, foot, side * hz), bm)
    s.part(piece, "feet", bm, "concrete", bevel=0.02)
    bm = bmesh.new()
    for side in (-1, 1):
        z = side * (hz - 0.22)
        box((-0.045, foot, z - 0.045), (0.045, hy - 0.04, z + 0.045), bm)
        box((-0.06, hy - 0.04, z - 0.06), (0.06, hy, z + 0.06), bm)
    for y in (-0.62, 0.55):
        box((-0.03, y - 0.025, -hz + 0.2), (0.03, y + 0.025, hz - 0.2), bm)
    s.part(piece, "frame", bm, "steel", bevel=0.005)
    bm = bmesh.new()
    z = -hz + 0.34
    while z < hz - 0.3:
        points = [(z - 0.03, -0.82), (z + 0.03, -0.82), (z + 0.03, 0.8), (z, 0.9), (z - 0.03, 0.8)]
        bm_prism(points, "x", 0.032, 0.052, bm=bm)
        z += 0.14
    s.part(piece, "pales", bm, "steel")


def build_light_pole(s, piece, size):
    hx, hy, hz = half(size)
    footing_top = -hy + 0.45
    s.part(piece, "footing", box((-hx, -hy, -hz), (hx, footing_top, hz)), "concrete", bevel=0.03)
    bm = bmesh.new()
    box((-0.18, footing_top, -0.18), (0.18, footing_top + 0.04, 0.18), bm)
    bolts(bm, [(x, footing_top + 0.065, z) for x in (-0.13, 0.13) for z in (-0.13, 0.13)], "y", radius=0.022, length=0.05)
    s.part(piece, "base", bm, "steel", bevel=0.004)
    pole_top = hy - 0.6
    bm = bmesh.new()
    bm_cylinder((0.0, (footing_top + 0.04 + pole_top) / 2, 0.0), "y", 0.11, pole_top - footing_top - 0.04, segments=8,
                bm=bm, radius_end=0.07)
    bm_cylinder((0.0, footing_top + 0.2, 0.0), "y", 0.135, 0.28, segments=8, bm=bm)
    bm_cylinder((0.0, pole_top + 0.03, 0.0), "y", 0.085, 0.06, segments=8, bm=bm)
    box((0.09, footing_top + 0.55, -0.05), (0.125, footing_top + 0.9, 0.05), bm)
    s.part(piece, "pole", bm, "steel")
    bm = bmesh.new()
    bm_tube(bm, (0.0, pole_top - 0.1, 0.0), (0.45, pole_top + 0.3, 0.0), 0.045, segments=8)
    bm_tube(bm, (0.45, pole_top + 0.3, 0.0), (1.15, pole_top + 0.4, 0.0), 0.045, segments=8)
    box((1.0, pole_top + 0.3, -0.16), (1.75, pole_top + 0.5, 0.16), bm)
    s.part(piece, "head", bm, "steel", bevel=0.02)
    s.part(piece, "lens", box((1.08, pole_top + 0.25, -0.12), (1.68, pole_top + 0.3, 0.12)), "glass")


def build_barrier(s, piece, size):
    """A concrete safety barrier, 0.95 m tall, along z."""
    hx, hy, hz = half(size)
    top = hy - 0.05
    profile = [(-hx, -hy), (hx, -hy), (hx, -hy + 0.1), (0.15, -hy + 0.25), (0.08, top), (-0.08, top),
               (-0.15, -hy + 0.25), (-hx, -hy + 0.1)]
    bm = bm_prism(profile, "z", -hz + 0.02, hz - 0.02)
    s.part(piece, "body", bm, "concrete", bevel=0.02)
    bm = bmesh.new()
    for side in (-1, 1):
        box((-0.05, -0.25, side * (hz - 0.02)), (0.05, 0.15, side * hz), bm)
        bm_cylinder((0.0, -0.05, side * (hz - 0.01)), "z", 0.03, 0.03, segments=8, bm=bm)
    s.part(piece, "connectors", bm, "steel", bevel=0.004)


def build_container(s, piece, size):
    """A shipping container along z, its doors at +z."""
    hx, hy, hz = half(size)
    bm = bmesh.new()
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((sx * (hx - 0.15), -hy, sz * (hz - 0.19)), (sx * (hx - 0.01), hy, sz * (hz - 0.01)), bm)
        box((sx * (hx - 0.12), -hy, -hz + 0.19), (sx * hx, -hy + 0.22, hz - 0.19), bm)
        box((sx * (hx - 0.12), hy - 0.16, -hz + 0.19), (sx * hx, hy, hz - 0.19), bm)
    for sz in (-1, 1):
        box((-hx + 0.15, -hy, sz * (hz - 0.2)), (hx - 0.15, -hy + 0.25, sz * hz), bm)
        box((-hx + 0.15, hy - 0.2, sz * (hz - 0.2)), (hx - 0.15, hy, sz * hz), bm)
    s.part(piece, "frame", bm, "steel", bevel=0.01)
    bm = bmesh.new()
    for sx in (-1, 1):
        for sz in (-1, 1):
            for y0 in (-hy, hy - 0.12):
                box((sx * (hx - 0.18), y0, sz * (hz - 0.18)), (sx * hx, y0 + 0.12, sz * hz), bm)
    s.part(piece, "castings", bm, "steel", bevel=0.01)
    bm = bmesh.new()
    y0, y1 = -hy + 0.22, hy - 0.16
    for sx in (-1, 1):
        outer = sx * (hx - 0.02)
        inner = sx * (hx - 0.07)
        profile = []
        count = round((2 * hz - 0.4) / 0.28)
        step = (2 * hz - 0.4) / count
        for k in range(count):
            z0 = -hz + 0.2 + k * step
            profile += [(inner, z0), (inner, z0 + step * 0.3), (outer, z0 + step * 0.42), (outer, z0 + step * 0.88)]
        profile.append((inner, hz - 0.2))
        back = [(x - sx * 0.02, z) for x, z in reversed(profile)]
        bm_prism(profile + back, "y", y0, y1, bm=bm)
    s.part(piece, "sides", bm, "steel")
    bm = bmesh.new()
    box((-hx + 0.12, hy - 0.07, -hz + 0.2), (hx - 0.12, hy - 0.03, hz - 0.2), bm)
    z = -hz + 0.5
    while z < hz - 0.4:
        box((-hx + 0.12, hy - 0.03, z - 0.05), (hx - 0.12, hy - 0.012, z + 0.05), bm)
        z += 0.6
    box((-hx + 0.12, -hy + 0.03, -hz + 0.2), (hx - 0.12, -hy + 0.12, hz - 0.2), bm)
    s.part(piece, "roof_floor", bm, "steel", bevel=0.004)
    # The doors, with their locking bars, at +z; a ribbed end wall at -z.
    bm = bmesh.new()
    dy0, dy1 = -hy + 0.25, hy - 0.2
    for sx in (-1, 1):
        box((sx * 0.01, dy0, hz - 0.07), (sx * (hx - 0.15), dy1, hz - 0.04), bm)
        for y in (-0.62, 0.0, 0.62):
            box((sx * 0.04, y - 0.06, hz - 0.04), (sx * (hx - 0.18), y + 0.06, hz - 0.02), bm)
        for y in (dy0 + 0.35, dy1 - 0.35):
            box((sx * (hx - 0.2), y - 0.08, hz - 0.05), (sx * (hx - 0.15), y + 0.08, hz - 0.01), bm)
    box((-hx + 0.15, dy0, -hz + 0.04), (hx - 0.15, dy1, -hz + 0.08), bm)
    for x in (-0.75, -0.25, 0.25, 0.75):
        box((x - 0.07, dy0, -hz + 0.02), (x + 0.07, dy1, -hz + 0.04), bm)
    s.part(piece, "ends", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    for x in (-0.95, -0.35, 0.35, 0.95):
        bm_tube(bm, (x, dy0 + 0.05, hz - 0.03), (x, dy1 - 0.05, hz - 0.03), 0.024, segments=8)
        box((x - 0.05, -0.1, hz - 0.03), (x + 0.12 * (1 if x > 0 else -1), -0.04, hz - 0.006), bm)
    s.part(piece, "bars", bm, "steel")


def build_storage_tank(s, piece, size):
    hx, hy, hz = half(size)
    radius = 2.8
    base_top = -hy + 0.3
    shell_top = 3.0
    s.part(piece, "foundation", bm_cylinder((0.0, -hy + 0.15, 0.0), "y", 3.0, 0.3, segments=32), "concrete", bevel=0.03)
    # The shell is a plate round an empty inside, closed by the foundation and
    # the roof, so the tank's cubes are its walls. Its sides are smooth and
    # its rims flat, as a cylinder's are.
    bm = bm_ring(bmesh.new(), base_top, shell_top, radius - 0.03, radius)
    bm.normal_update()
    for face in bm.faces:
        face.smooth = abs(face.normal.z) < 0.5
    s.part(piece, "shell", bm, "steel")
    bm = bmesh.new()
    bm_ring(bm, base_top, base_top + 0.12, radius - 0.01, radius + 0.08)
    for y in (-2.0, -0.3, 1.4):
        bm_ring(bm, y - 0.025, y + 0.025, radius - 0.01, radius + 0.03)
    bm_ring(bm, shell_top - 0.05, shell_top + 0.05, radius - 0.01, radius + 0.1)
    s.part(piece, "rings", bm, "steel")
    bm = bm_cylinder((0.0, shell_top + 0.35, 0.0), "y", radius + 0.06, 0.7, segments=32, radius_end=0.4)
    bm_cylinder((0.0, shell_top + 0.8, 0.0), "y", 0.32, 0.26, segments=12, bm=bm)
    bm_cylinder((0.0, shell_top + 0.92, 0.0), "y", 0.4, 0.05, segments=12, bm=bm)
    s.part(piece, "roof", bm, "steel")
    # A ladder up the +z side, a nozzle on +x and a manhole on -x.
    bm = bmesh.new()
    lz = radius + 0.15
    for x in (-0.22, 0.22):
        bm_tube(bm, (x, base_top + 0.1, lz), (x, shell_top + 0.25, lz), 0.025, segments=8)
        for y in (base_top + 0.8, 0.5, shell_top - 0.3):
            bm_tube(bm, (x, y, radius - 0.02), (x, y, lz), 0.018, segments=6)
    y = base_top + 0.3
    while y < shell_top + 0.1:
        bm_tube(bm, (-0.22, y, lz), (0.22, y, lz), 0.016, segments=6)
        y += 0.3
    bm_tube(bm, (radius - 0.05, -hy + 1.0, 0.0), (hx - 0.04, -hy + 1.0, 0.0), 0.15, segments=12)
    bm_cylinder((hx - 0.03, -hy + 1.0, 0.0), "x", 0.25, 0.05, segments=12, bm=bm)
    bm_cylinder((-radius - 0.03, -hy + 1.4, 0.0), "x", 0.42, 0.06, segments=16, bm=bm)
    bolts(bm, [(-radius - 0.065, -hy + 1.4 + 0.34 * math.sin(t), 0.34 * math.cos(t))
               for t in (2 * math.pi * k / 10 for k in range(10))], "x", radius=0.025, length=0.02)
    s.part(piece, "fittings", bm, "steel")


def build_catwalk_deck(s, piece, size):
    """The catwalk's deck: channel stringers, cross beams and a ribbed plate,
    along x; the railings are kit railings standing on its edges."""
    hx, hy, hz = half(size)
    plate = hy - 0.05
    bm = bmesh.new()
    for side in (-1, 1):
        box((-hx, -hy, side * (hz - 0.04)), (hx, plate, side * hz), bm)
        box((-hx, plate - 0.04, side * (hz - 0.18)), (hx, plate, side * hz), bm)
        box((-hx, -hy, side * (hz - 0.18)), (hx, -hy + 0.04, side * hz), bm)
    s.part(piece, "stringers", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    x = -hx + 0.5
    while x < hx:
        box((x - 0.04, -hy + 0.12, -hz + 0.04), (x + 0.04, plate - 0.04, hz - 0.04), bm)
        x += 1.0
    for side in (-1, 1):
        box((side * (hx - 0.03), -hy, -hz + 0.04), (side * hx, plate - 0.04, hz - 0.04), bm)
        bolts(bm, [(side * (hx - 0.04), y, z) for y in (-0.12, 0.05) for z in (-1.0, 0.0, 1.0)], "x", length=0.02)
    s.part(piece, "beams", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    box((-hx, plate, -hz), (hx, plate + 0.03, hz), bm)
    x = -hx + 0.25
    while x < hx:
        box((x - 0.02, plate + 0.03, -hz + 0.5), (x + 0.02, hy, hz - 0.5), bm)
        x += 0.5
    s.part(piece, "plate", bm, "steel", bevel=0.003)


def build_catwalk_leg(s, piece, size):
    """A trestle under each end of the catwalk: two columns, a cap beam and
    cross bracing."""
    hx, hy, hz = half(size)
    cap = hy - 0.25
    bm = bmesh.new()
    for side in (-1, 1):
        h_column(bm, 0.0, side * (hz - 0.2), -hy + 0.03, cap, 0.3, flanges_across="z")
    s.part(piece, "columns", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    box((-0.2, cap + 0.21, -hz), (0.2, hy, hz), bm)
    box((-0.2, cap, -hz), (0.2, cap + 0.04, hz), bm)
    box((-0.015, cap + 0.04, -hz), (0.015, cap + 0.21, hz), bm)
    for side in (-1, 1):
        box((-0.22, -hy, side * (hz - 0.42)), (0.22, -hy + 0.03, side * hz), bm)
        bolts(bm, [(x, -hy + 0.045, side * (hz - 0.2) + dz) for x in (-0.15, 0.15) for dz in (-0.15, 0.15)], "y",
              radius=0.022, length=0.03)
    s.part(piece, "plates", bm, "steel", bevel=0.004)
    bm = bmesh.new()
    inner = hz - 0.36
    for y0, y1 in ((-hy + 0.3, -0.05), (0.05, cap - 0.1)):
        bm_box_between(bm, (0.0, y0, -inner), (0.0, y1, inner), 0.02, 0.1)
        bm_box_between(bm, (0.0, y0, inner), (0.0, y1, -inner), 0.02, 0.1)
    box((-0.04, -0.06, -inner), (0.04, 0.06, inner), bm)
    s.part(piece, "bracing", bm, "steel", bevel=0.003)


def build_water_tower_leg(s, piece, size):
    """A laced lattice column on a concrete footing."""
    hx, hy, hz = half(size)
    footing = -hy + 0.6
    s.part(piece, "footing", box((-hx, -hy, -hz), (hx, footing, hz)), "concrete", bevel=0.04)
    bm = bmesh.new()
    box((-0.45, footing, -0.45), (0.45, footing + 0.04, 0.45), bm)
    bolts(bm, [(x, footing + 0.06, z) for x in (-0.36, 0.36) for z in (-0.36, 0.36)], "y", radius=0.03, length=0.04)
    box((-hx, hy - 0.06, -hz), (hx, hy, hz), bm)
    s.part(piece, "plates", bm, "steel", bevel=0.004)
    y0, y1 = footing + 0.04, hy - 0.06
    bm = bmesh.new()
    c = 0.42
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((sx * (c - 0.1), y0, sz * (c - 0.015)), (sx * c, y1, sz * c), bm)
            box((sx * (c - 0.015), y0, sz * (c - 0.1)), (sx * c, y1, sz * c), bm)
    s.part(piece, "angles", bm, "steel", bevel=0.003)
    bm = bmesh.new()
    panel = 0.75
    count = int((y1 - y0 - 0.3) / panel)
    for face in range(4):
        for k in range(count):
            ya = y0 + 0.15 + k * panel
            yb = ya + panel
            sign = 1 if k % 2 == 0 else -1
            a, c2 = -0.36 * sign, 0.36 * sign
            if face < 2:
                z = (1 if face == 0 else -1) * (c - 0.008)
                bm_box_between(bm, (a, ya, z), (c2, yb, z), 0.06, 0.012, up=(0.0, 0.0, 1.0))
            else:
                x = (1 if face == 2 else -1) * (c - 0.008)
                bm_box_between(bm, (x, ya, a), (x, yb, c2), 0.06, 0.012, up=(1.0, 0.0, 0.0))
    for y in (y0 + 0.1, y0 + (y1 - y0) / 3, y0 + 2 * (y1 - y0) / 3, y1 - 0.1):
        for side in (-1, 1):
            box((-c, y - 0.04, side * (c - 0.012)), (c, y + 0.04, side * c), bm)
            box((side * (c - 0.012), y - 0.04, -c), (side * c, y + 0.04, c), bm)
    s.part(piece, "lacing", bm, "steel")


def build_water_tower_tank(s, piece, size):
    """The water tower's tank on its ring girder, with a walkway round it."""
    hx, hy, hz = half(size)
    radius = 3.2
    girder_top = -hy + 0.4
    bm = bmesh.new()
    for side in (-1, 1):
        box((-hx, -hy, side * (hz - 0.5)), (hx, girder_top, side * hz), bm)
        box((side * (hx - 0.5), -hy, -hz + 0.5), (side * hx, girder_top, hz - 0.5), bm)
    box((-hx + 0.5, -hy + 0.05, -0.2), (hx - 0.5, girder_top, 0.2), bm)
    box((-0.2, -hy + 0.05, -hz + 0.5), (0.2, girder_top, hz - 0.5), bm)
    s.part(piece, "girder", bm, "steel", bevel=0.01)
    bottom = girder_top + 0.7
    shell_top = hy - 0.1
    # The tank is a plate round an empty drum, as the storage tank's shell is,
    # so its cubes are its walls: a funnel closed at its foot and a wall closed
    # by a lid. Their 32 sides and radii are the solid funnel's and drum's, so
    # the tank looks the same from outside.
    bm = bm_cone_plate(bmesh.new(), girder_top, bottom, 0.6, radius, PLATE)
    bm_lathe(bm, [(radius - PLATE, bottom), (radius, bottom), (radius, shell_top), (0.0, shell_top),
                  (0.0, shell_top - PLATE), (radius - PLATE, shell_top - PLATE)])
    s.part(piece, "shell", bm, "steel")
    bm = bmesh.new()
    for y in (bottom + 1.2, bottom + 2.4):
        bm_ring(bm, y - 0.025, y + 0.025, radius - 0.01, radius + 0.03)
    bm_ring(bm, shell_top, hy, radius - 0.4, radius + 0.08)
    bm_ring(bm, bottom - 0.06, bottom, radius - 0.01, hx - 0.05)
    s.part(piece, "rings", bm, "steel")
    bm = bmesh.new()
    rail_r = hx - 0.1
    posts = 20
    for k in range(posts):
        t = 2 * math.pi * k / posts
        bm_tube(bm, (rail_r * math.cos(t), bottom, rail_r * math.sin(t)),
                (rail_r * math.cos(t), bottom + 1.0, rail_r * math.sin(t)), 0.022, segments=6)
    for y, r in ((bottom + 1.0, 0.028), (bottom + 0.5, 0.02)):
        for k in range(posts):
            t0 = 2 * math.pi * k / posts
            t1 = 2 * math.pi * (k + 1) / posts
            bm_tube(bm, (rail_r * math.cos(t0), y, rail_r * math.sin(t0)),
                    (rail_r * math.cos(t1), y, rail_r * math.sin(t1)), r, segments=6)
    lx = -radius - 0.15
    for z in (-0.22, 0.22):
        bm_tube(bm, (lx, bottom, z), (lx, hy - 0.05, z), 0.025, segments=6)
    y = bottom + 0.3
    while y < hy - 0.1:
        bm_tube(bm, (lx, y, -0.22), (lx, y, 0.22), 0.016, segments=6)
        y += 0.3
    bm_tube(bm, (0.0, girder_top, 0.0), (0.0, -hy + 0.05, 0.0), 0.15, segments=12)
    s.part(piece, "walkway", bm, "steel")


def build_water_tower_roof(s, piece, size):
    hx, hy, hz = half(size)
    radius = 3.35
    apex = hy - 0.4
    # The cone is a plate round an empty inside, closed at its base by a disc,
    # with the solid cone's 32 sides, radii and height; the trim's collar
    # covers its open top.
    s.part(piece, "cone", bm_cone_plate(bmesh.new(), -hy, apex, radius, 0.35, PLATE), "steel")
    bm = bmesh.new()
    bm_ring(bm, -hy, -hy + 0.1, radius - 0.2, radius + 0.08)
    for k in range(12):
        t = 2 * math.pi * k / 12
        lo = (radius + 0.01) * math.cos(t), -hy + 0.1, (radius + 0.01) * math.sin(t)
        hi = 0.4 * math.cos(t), apex - 0.02, 0.4 * math.sin(t)
        bm_box_between(bm, lo, hi, 0.07, 0.05)
    bm_cylinder((0.0, apex + 0.1, 0.0), "y", 0.36, 0.2, segments=12, bm=bm)
    bm_cylinder((0.0, apex + 0.28, 0.0), "y", 0.12, 0.2, segments=8, bm=bm)
    bm_cylinder((0.0, hy - 0.04, 0.0), "y", 0.15, 0.08, segments=8, bm=bm)
    s.part(piece, "trim", bm, "steel")


class Piece:
    def __init__(self, size, surface, build, big, crumble=0, tilt=12.0, seed=1):
        self.size = size
        self.surface = surface
        self.build = build
        self.big = big
        self.crumble = crumble
        self.tilt = tilt
        self.seed = seed


# id: size (x, y, z), main surface, builder, then how it breaks: the number of
# first cells, how many of them crumble on into small pieces, and how far the
# cutting planes tilt, in degrees.
PIECES = {
    "brick_wall": Piece((4.0, 4.5, 0.5), "brick", build_brick_wall, 4, crumble=1, tilt=14.0, seed=11),
    "window_wall": Piece((4.0, 4.5, 0.5), "brick", build_window_wall, 4, crumble=1, tilt=14.0, seed=12),
    "concrete_wall": Piece((4.0, 4.5, 0.5), "concrete", build_concrete_wall, 4, crumble=1, tilt=10.0, seed=13),
    "floor_slab": Piece((10.0, 0.5, 10.0), "concrete", build_floor_slab, 8, tilt=8.0, seed=14),
    "concrete_pillar": Piece((1.0, 4.5, 1.0), "concrete", build_concrete_pillar, 6, tilt=12.0, seed=15),
    "steel_beam": Piece((0.5, 0.5, 10.0), "steel", build_steel_beam, 5, tilt=10.0, seed=16),
    "steel_column": Piece((0.5, 4.5, 0.5), "steel", build_steel_column, 5, tilt=10.0, seed=17),
    "stairs": Piece((1.5, 5.0, 5.0), "steel", build_stairs, 6, tilt=8.0, seed=18),
    "corrugated_roof": Piece((10.0, 0.5, 5.0), "steel", build_corrugated_roof, 8, tilt=12.0, seed=19),
    "railing": Piece((0.5, 1.0, 4.0), "steel", build_railing, 5, tilt=4.0, seed=20),
    "fence_panel": Piece((0.5, 2.0, 3.0), "steel", build_fence_panel, 6, tilt=10.0, seed=21),
    "light_pole": Piece((0.5, 9.0, 0.5), "steel", build_light_pole, 10, tilt=6.0, seed=22),
    "barrier": Piece((0.5, 1.0, 3.0), "concrete", build_barrier, 5, tilt=4.0, seed=23),
    "container": Piece((2.5, 2.5, 12.0), "steel", build_container, 8, tilt=8.0, seed=24),
    "storage_tank": Piece((6.0, 8.0, 6.0), "steel", build_storage_tank, 10, tilt=10.0, seed=25),
    "catwalk_deck": Piece((16.0, 0.5, 3.0), "steel", build_catwalk_deck, 10, tilt=10.0, seed=26),
    "catwalk_leg": Piece((0.5, 4.5, 3.0), "steel", build_catwalk_leg, 5, tilt=8.0, seed=27),
    "water_tower_leg": Piece((1.0, 12.0, 1.0), "steel", build_water_tower_leg, 10, tilt=8.0, seed=28),
    "water_tower_tank": Piece((7.0, 5.0, 7.0), "steel", build_water_tower_tank, 10, tilt=10.0, seed=29),
    "water_tower_roof": Piece((7.0, 2.0, 7.0), "steel", build_water_tower_roof, 6, tilt=10.0, seed=30),
}
# The landmarks, each modelled whole in its own collection.
LANDMARKS = {"catwalk": ["catwalk_deck", "catwalk_leg"],
             "water_tower": ["water_tower_leg", "water_tower_tank", "water_tower_roof"]}


# --- Joining a piece ------------------------------------------------------------------

def slots_of(piece_id, materials):
    """The piece's materials, its main surface first, then the others it uses."""
    used = []
    for obj in bpy.data.collections[piece_id].objects:
        if obj.type == "MESH" and obj.data.materials[0].name not in used:
            used.append(obj.data.materials[0].name)
    main = PIECES[piece_id].surface
    return [materials[main]] + [materials[name] for name in used if name != main]


def joined_mesh(piece_id, slots):
    """One mesh of every part of the piece with its bevels, in piece space."""
    names = [m.name for m in slots]
    depsgraph = bpy.context.evaluated_depsgraph_get()
    joined = bmesh.new()
    scratch = bpy.data.meshes.new("scratch")
    for obj in bpy.data.collections[piece_id].objects:
        if obj.type != "MESH":
            continue
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        part = bmesh.new()
        part.from_mesh(mesh)
        evaluated.to_mesh_clear()
        part.transform(obj.matrix_local)
        index = names.index(obj.data.materials[0].name)
        for face in part.faces:
            face.material_index = index
        part.to_mesh(scratch)
        part.free()
        joined.from_mesh(scratch)
    bpy.data.meshes.remove(scratch)
    mesh = bpy.data.meshes.new(f"{piece_id}.joined")
    joined.to_mesh(mesh)
    joined.free()
    for material in slots:
        mesh.materials.append(material)
    return mesh


def triangles(mesh):
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


def bounds_of(mesh):
    """The mesh's box in Godot coordinates, as (lo, hi)."""
    points = [godot(v.co) for v in mesh.vertices]
    return (Vector(min(p[i] for p in points) for i in range(3)), Vector(max(p[i] for p in points) for i in range(3)))


# --- Cutting a piece into fragments ------------------------------------------------------

class Cell:
    """A convex cell of space, a closed bmesh in Blender coordinates."""

    def __init__(self, bm):
        self.bm = bm

    def bounds(self, clip=None):
        """Its box in Godot coordinates, clipped to another box if given."""
        points = [godot(v.co) for v in self.bm.verts]
        lo = Vector(min(p[i] for p in points) for i in range(3))
        hi = Vector(max(p[i] for p in points) for i in range(3))
        if clip:
            lo = Vector(max(lo[i], clip[0][i]) for i in range(3))
            hi = Vector(min(hi[i], clip[1][i]) for i in range(3))
        return lo, hi

    def extent(self, clip):
        lo, hi = self.bounds(clip)
        return max(hi[i] - lo[i] for i in range(3))

    def split(self, rng, tilt, clip):
        """Two cells, either side of a plane across its longest axis, near
        its middle and tilted a little at random."""
        lo, hi = self.bounds(clip)
        sizes = [hi[i] - lo[i] for i in range(3)]
        axis = sizes.index(max(sizes))
        point = (lo + hi) / 2
        point[axis] += rng.uniform(-0.15, 0.15) * sizes[axis]
        normal = Vector((0.0, 0.0, 0.0))
        normal[axis] = 1.0
        # Tilted by tilt degrees or a little less, at least 3, about a random
        # line across the axis, so no cut is square to the model's faces.
        angle = math.radians(rng.uniform(max(3.0, tilt * 0.4), max(3.0, tilt)))
        across = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        across[axis] = 0.0
        if across.length < 1e-3:
            across[(axis + 1) % 3] = 1.0
        normal = (normal * math.cos(angle) + across.normalized() * math.sin(angle)).normalized()
        halves = []
        for keep_below in (True, False):
            bm = self.bm.copy()
            result = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6,
                                            plane_co=b(*point), plane_no=b(*normal),
                                            clear_outer=keep_below, clear_inner=not keep_below)
            edges = [e for e in result["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and e.is_valid]
            bmesh.ops.contextual_create(bm, geom=edges)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            halves.append(Cell(bm))
        return halves


def plan_cells(piece, model_bounds):
    """The cells a piece is cut into: its bounds split into piece.big cells,
    the largest first, then piece.crumble of them split on into crumbs."""
    rng = random.Random(piece.seed)
    lo = model_bounds[0] - Vector((CUT_MARGIN,) * 3)
    hi = model_bounds[1] + Vector((CUT_MARGIN,) * 3)
    cells = [Cell(box(lo, hi))]
    while len(cells) < piece.big:
        largest = max(cells, key=lambda cell: cell.extent(model_bounds))
        cells.remove(largest)
        cells += largest.split(rng, piece.tilt, model_bounds)
    crumbled = rng.sample(range(len(cells)), piece.crumble)
    result = [cell for i, cell in enumerate(cells) if i not in crumbled]
    for i in crumbled:
        stack = [cells[i]]
        while stack:
            cell = stack.pop()
            if cell.extent(model_bounds) < CRUMB:
                result.append(cell)
            else:
                stack += cell.split(rng, piece.tilt, model_bounds)
    return result


class Cutter:
    """Intersects a piece with one cell at a time, the cut faces taking the
    piece's main material, or the slot cut() is given."""

    def __init__(self):
        scratch = bpy.data.collections.new("cutting")
        bpy.context.scene.collection.children.link(scratch)
        self.operand = bpy.data.objects.new("cut_operand", bpy.data.meshes.new("cut_operand"))
        self.cell = bpy.data.objects.new("cut_cell", bpy.data.meshes.new("cut_cell"))
        for obj in (self.operand, self.cell):
            scratch.objects.link(obj)
        self.operand.hide_render = True
        modifier = self.cell.modifiers.new("Intersect", "BOOLEAN")
        modifier.operation = "INTERSECT"
        modifier.solver = "EXACT"
        modifier.use_self = True
        modifier.use_hole_tolerant = True
        modifier.material_mode = "INDEX"
        modifier.object = self.operand
        self.slots = []

    def set_piece(self, mesh, slots):
        """Cuts the next cells from this mesh, which stays the caller's."""
        self.operand.data = mesh
        self.slots = slots

    def cut(self, cell, material=0):
        """The piece's geometry inside the cell, as a mesh, or None; its cut
        faces take the slot `material`."""
        bm = cell.bm.copy()
        for face in bm.faces:
            face.material_index = material
        mesh = bpy.data.meshes.new("cut_cell")
        bm.to_mesh(mesh)
        bm.free()
        for material in self.slots:
            mesh.materials.append(material)
        old = self.cell.data
        self.cell.data = mesh
        bpy.data.meshes.remove(old)
        depsgraph = bpy.context.evaluated_depsgraph_get()
        depsgraph.update()
        result = bpy.data.meshes.new_from_object(self.cell.evaluated_get(depsgraph))
        if len(result.polygons) == 0:
            bpy.data.meshes.remove(result)
            return None
        return result


def fragments_of(piece_id, mesh, slots, cutter):
    """The piece's fragments as bmeshes in piece space, slivers joined to
    their nearest neighbour."""
    piece = PIECES[piece_id]
    model_bounds = bounds_of(mesh)
    cutter.set_piece(mesh, slots)
    pieces = []
    for cell in plan_cells(piece, model_bounds):
        result = cutter.cut(cell)
        cell.bm.free()
        if result is None:
            continue
        bm = bmesh.new()
        bm.from_mesh(result)
        bpy.data.meshes.remove(result)
        pieces.append(bm)

    def centre_and_extent(bm):
        points = [godot(v.co) for v in bm.verts]
        lo = Vector(min(p[i] for p in points) for i in range(3))
        hi = Vector(max(p[i] for p in points) for i in range(3))
        return (lo + hi) / 2, max(hi[i] - lo[i] for i in range(3))

    slivers = [bm for bm in pieces if centre_and_extent(bm)[1] < SLIVER]
    kept = [bm for bm in pieces if bm not in slivers]
    for sliver in slivers:
        centre = centre_and_extent(sliver)[0]
        nearest = min(kept, key=lambda bm: (centre_and_extent(bm)[0] - centre).length)
        scratch = bpy.data.meshes.new("sliver")
        sliver.to_mesh(scratch)
        nearest.from_mesh(scratch)
        bpy.data.meshes.remove(scratch)
        sliver.free()
    return kept


# --- Cutting a piece into cubes ----------------------------------------------------------

def cell_box(size, cell, grow=0.0):
    """A cell's box in Godot coordinates, as (lo, hi), grown on every side by grow."""
    lo = Vector(-size[n] / 2 + cell[n] * CELL - grow for n in range(3))
    hi = Vector(-size[n] / 2 + (cell[n] + 1) * CELL + grow for n in range(3))
    return lo, hi


def cell_centre(size, cell):
    """A cell's centre in Godot coordinates."""
    return Vector(-size[n] / 2 + (cell[n] + 0.5) * CELL for n in range(3))


def cells_touching(size, lo, hi):
    """Every cell touching a box in Godot coordinates, in the piece's box or out of it."""
    ranges = [range(math.floor((lo[n] + size[n] / 2) / CELL), math.ceil((hi[n] + size[n] / 2) / CELL))
              for n in range(3)]
    return [(i, j, k) for i in ranges[0] for j in ranges[1] for k in ranges[2]]


class Island:
    """One connected shell of a piece's joined mesh: its points in Blender
    coordinates, its faces as lists of point indices with their material
    slots and shading, and its box and its faces' boxes in Godot
    coordinates."""

    def __init__(self, verts, faces, materials, smooth):
        self.verts = verts
        self.faces = faces
        self.materials = materials
        self.smooth = smooth
        points = [godot(v) for v in verts]
        self.lo = Vector(min(p[n] for p in points) for n in range(3))
        self.hi = Vector(max(p[n] for p in points) for n in range(3))
        self.face_boxes = [(tuple(min(points[i][n] for i in face) for n in range(3)),
                            tuple(max(points[i][n] for i in face) for n in range(3))) for face in faces]
        self._tree = None

    def reaches_into(self, lo, hi):
        """Whether its box reaches into the box from lo to hi by more than
        CUT_GROW on every axis."""
        return all(self.lo[n] < hi[n] - CUT_GROW and self.hi[n] > lo[n] + CUT_GROW for n in range(3))

    def crosses(self, lo, hi):
        """Whether one of its faces may meet the box from lo to hi grown by
        CUT_GROW: one whose own box meets it. If none does, the box lies
        wholly inside the island or wholly outside it."""
        glo = [lo[n] - CUT_GROW for n in range(3)]
        ghi = [hi[n] + CUT_GROW for n in range(3)]
        return any(all(flo[n] <= ghi[n] and fhi[n] >= glo[n] for n in range(3)) for flo, fhi in self.face_boxes)

    def contains(self, point):
        """Whether a Godot point lies inside the island, a closed shell: the
        first face a ray from it meets faces along the ray, for most of
        INSIDE_RAYS. (The vehicle's nearest-face test is wrong beside a sharp
        edge, such as a flat cone's rim, where the nearest face can be the one
        the point is behind.)"""
        if self._tree is None:
            self._tree = BVHTree.FromPolygons(self.verts, self.faces)
        p = b(*point)
        votes = 0
        for ray in INSIDE_RAYS:
            location, normal, _index, _distance = self._tree.ray_cast(p, ray)
            votes += location is not None and normal.dot(ray) > 0.0
        return votes * 2 > len(INSIDE_RAYS)

    def add_to(self, bm):
        verts = [bm.verts.new(v) for v in self.verts]
        for face, material, smooth in zip(self.faces, self.materials, self.smooth):
            try:
                new = bm.faces.new([verts[i] for i in face])
            except ValueError:
                continue
            new.material_index = material
            new.smooth = smooth


def islands_of(mesh):
    """The connected shells of a mesh, found as the vehicle's islands_of finds
    them: faces joined through their edges."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.index_update()
    bm.faces.index_update()
    islands = []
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
                              [f.material_index for f in group], [f.smooth for f in group]))
    bm.free()
    return islands


def triangulated(mesh):
    """A copy of a mesh whose faces are its loop triangles, the triangles the
    glTF export draws it with, each keeping its face's material and shading.
    A cube cut from it has no face that crosses one of the whole model's
    triangles, so the normals its corners take from the whole model
    (shade_as_whole) interpolate inside each of its faces as the whole
    model's do."""
    mesh.calc_loop_triangles()
    result = bpy.data.meshes.new(f"{mesh.name}.triangulated")
    result.from_pydata([v.co.copy() for v in mesh.vertices], [],
                       [tuple(tri.vertices) for tri in mesh.loop_triangles])
    result.polygons.foreach_set("material_index", [tri.material_index for tri in mesh.loop_triangles])
    result.polygons.foreach_set("use_smooth", [tri.use_smooth for tri in mesh.loop_triangles])
    return result


def cut_cell(cutter, islands, slots, size, cell):
    """The piece's geometry in a cell, as a bmesh in piece space whose cut
    faces take the last of the slots, cut from the islands whose faces cross
    the cell; None where there is none. Only those cost a boolean: a cell
    wholly inside an island is its whole box, of cut faces, and one that no
    island reaches into or crosses is empty."""
    lo, hi = cell_box(size, cell)
    near = [island for island in islands if island.reaches_into(lo, hi)]
    crossing = [island for island in near if island.crosses(lo, hi)]
    centre = cell_centre(size, cell)
    if any(island.contains(centre) for island in near if island not in crossing):
        bm = box(*cell_box(size, cell, CUT_GROW))
        for face in bm.faces:
            face.material_index = len(slots) - 1
        return bm
    if not crossing:
        return None
    operand = bmesh.new()
    for island in crossing:
        island.add_to(operand)
    mesh = bpy.data.meshes.new("cube_operand")
    operand.to_mesh(mesh)
    operand.free()
    for material in slots:
        mesh.materials.append(material)
    previous = cutter.operand.data
    cutter.set_piece(mesh, slots)
    shape = Cell(box(*cell_box(size, cell, CUT_GROW)))
    result = cutter.cut(shape, material=len(slots) - 1)
    shape.bm.free()
    cutter.set_piece(previous, slots)
    bpy.data.meshes.remove(mesh)
    if result is None:
        return None
    bm = bmesh.new()
    bm.from_mesh(result)
    bpy.data.meshes.remove(result)
    return bm


def cubes_of(piece_id, mesh, slots, cutter):
    """The piece cut into cubes: maps each cube's cell (i, j, k), in Godot's
    axes, to a bmesh in piece space, the piece's mesh, triangulated as its
    export is (triangulated), intersected with the cell. The slots end with
    the cut material, which the cut faces take. A cell of the piece's box is a
    cube when the piece fills MIN_CUBE_VOLUME of it; smaller scraps, and the
    geometry in cells outside the box, join the nearest cube, by the distance
    between cell centres."""
    size = PIECES[piece_id].size
    grid = [round(size[n] / CELL) for n in range(3)]
    triangles_only = triangulated(mesh)
    islands = islands_of(triangles_only)
    bpy.data.meshes.remove(triangles_only)
    cubes, scraps = {}, {}
    for cell in cells_touching(size, *bounds_of(mesh)):
        bm = cut_cell(cutter, islands, slots, size, cell)
        if bm is None:
            continue
        inside = all(0 <= cell[n] < grid[n] for n in range(3))
        if inside and bm.calc_volume() >= MIN_CUBE_VOLUME:
            cubes[cell] = bm
        else:
            scraps[cell] = bm
    for cell, scrap in scraps.items():
        centre = cell_centre(size, cell)
        nearest = min(cubes, key=lambda c: ((cell_centre(size, c) - centre).length, c))
        scratch = bpy.data.meshes.new("scrap")
        scrap.to_mesh(scratch)
        cubes[nearest].from_mesh(scratch)
        bpy.data.meshes.remove(scratch)
        scrap.free()
    return cubes


# --- Export ----------------------------------------------------------------------------

def export(objects, path):
    MODELS.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_animations=False)


def export_piece(piece_id, mesh, fragments, slots, collection):
    """Exports the whole piece and its fragments; returns the fragments'
    largest extents."""
    whole = bpy.data.objects.new(piece_id, mesh)
    collection.objects.link(whole)
    export([whole], MODELS / f"{piece_id}.glb")
    objects, extents = [], []
    for i, bm in enumerate(fragments):
        points = [v.co.copy() for v in bm.verts]
        lo = Vector(min(p[k] for p in points) for k in range(3))
        hi = Vector(max(p[k] for p in points) for k in range(3))
        centre = (lo + hi) / 2
        bmesh.ops.translate(bm, vec=-centre, verts=bm.verts)
        fragment_mesh = bpy.data.meshes.new(f"{piece_id}.frag_{i}")
        bm.to_mesh(fragment_mesh)
        bm.free()
        # The exact boolean can leave a degenerate face where a cut grazes an
        # edge; the exporter would warn of it.
        if fragment_mesh.validate():
            print(f"{piece_id}: frag_{i} had invalid geometry, removed")
        for material in slots:
            fragment_mesh.materials.append(material)
        obj = bpy.data.objects.new(f"frag_{i}", fragment_mesh)
        obj.location = centre
        collection.objects.link(obj)
        objects.append(obj)
        extents.append(max(hi[k] - lo[k] for k in range(3)))
    export(objects, MODELS / f"{piece_id}_fragments.glb")
    for obj in objects + [whole]:
        data = obj.data
        bpy.data.objects.remove(obj)
        if data.users == 0:
            bpy.data.meshes.remove(data)
    return extents


class SurfaceNormals:
    """The shading normals of a piece's whole mesh, for its cubes. A cube's
    corner on a cell's cut lies inside a face of the model, where the whole
    model interpolates its normal between the face's corners; the cube
    itself, with a flat cut face beside it, would smooth it only over its own
    faces, and give a side of a round shell its flat normal."""

    def __init__(self, mesh):
        normals = [n.vector.copy() for n in mesh.corner_normals]
        points = [v.co.copy() for v in mesh.vertices]
        mesh.calc_loop_triangles()
        self.triangles = [([points[i] for i in tri.vertices], [normals[i] for i in tri.loops], tri.normal.copy())
                          for tri in mesh.loop_triangles]
        self.tree = BVHTree.FromPolygons(points, [tri.vertices for tri in mesh.loop_triangles], all_triangles=True)

    def at(self, point, face_normal):
        """The whole mesh's normal at a point of a face with that normal, in
        the nearest of its faces that lies in the same plane within
        NORMAL_REACH; None where there is none."""
        best = None
        for location, _normal, index, distance in self.tree.find_nearest_range(point, NORMAL_REACH):
            if self.triangles[index][2].dot(face_normal) >= COPLANAR and (best is None or distance < best[2]):
                best = (location, index, distance)
        if best is None:
            return None
        corners, normals, _plane = self.triangles[best[1]]
        weights = geometry.barycentric_transform(best[0], *corners, Vector((1, 0, 0)), Vector((0, 1, 0)),
                                                 Vector((0, 0, 1)))
        return (normals[0] * weights[0] + normals[1] * weights[1] + normals[2] * weights[2]).normalized()


def shade_as_whole(mesh, offset, surface, cut_slot):
    """Gives each corner of a cube's mesh, placed at offset in the piece, the
    whole piece's normal at its point, and each corner of a cut face the
    face's own; returns how many corners of the model's faces found no face
    of the whole mesh, and keep the cube's own normal."""
    normals = [n.vector.copy() for n in mesh.corner_normals]
    missed = 0
    for face in mesh.polygons:
        if face.material_index == cut_slot:
            for corner in face.loop_indices:
                normals[corner] = face.normal.copy()
            continue
        centre = face.center
        for corner in face.loop_indices:
            point = mesh.vertices[mesh.loops[corner].vertex_index].co
            toward = centre - point
            nudged = point + toward * min(1.0, NORMAL_NUDGE / max(toward.length, 1e-9))
            normal = surface.at(nudged + offset, face.normal)
            if normal is None:
                missed += 1
            else:
                normals[corner] = normal
    mesh.shade_smooth()
    mesh.normals_split_custom_set(normals)
    return missed


def export_cubes(piece_id, cubes, slots, collection, surface):
    """Exports the piece's cubes, each as a mesh cell_i_j_k centred on its
    cell and placed there, shaded as the whole piece (shade_as_whole);
    returns their triangles and the corners that kept their own normal."""
    size = PIECES[piece_id].size
    objects = []
    missed = 0
    for cell in sorted(cubes):
        bm = cubes[cell]
        centre = b(*cell_centre(size, cell))
        bmesh.ops.translate(bm, vec=-centre, verts=bm.verts)
        name = "cell_%d_%d_%d" % cell
        mesh = bpy.data.meshes.new(f"{piece_id}.{name}")
        bm.to_mesh(mesh)
        bm.free()
        # As for the fragments: the exact boolean can leave a degenerate face.
        if mesh.validate():
            print(f"{piece_id}: {name} had invalid geometry, removed")
        for material in slots:
            mesh.materials.append(material)
        missed += shade_as_whole(mesh, centre, surface, len(slots) - 1)
        obj = bpy.data.objects.new(name, mesh)
        obj.location = centre
        collection.objects.link(obj)
        objects.append(obj)
    export(objects, MODELS / f"{piece_id}_cubes.glb")
    count = sum(triangles(obj.data) for obj in objects)
    # Free the names for the next piece's cubes.
    for obj in objects:
        mesh = obj.data
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    return count, missed


# --- Preview ---------------------------------------------------------------------------

def render_preview(path):
    """Renders the laid-out kit with Eevee, for review."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
    world = bpy.data.worlds.new("preview")
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.55, 0.4, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(35))
    scene.collection.objects.link(sun)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.lens = 28
    scene.collection.objects.link(camera)
    scene.camera = camera
    target = b(28.0, 2.0, -8.0)
    camera.location = b(4.0, 26.0, 30.0)
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print(f"rendered {path}")


# --- Main ------------------------------------------------------------------------------

def lay_out(piece_ids):
    """An empty per piece, in rows, each parenting its piece's parts, so the
    saved scene shows the kit side by side; a landmark's pieces stand as
    they meet."""
    x, z, row_depth = 0.0, 0.0, 0.0
    placed = {}
    for piece_id in piece_ids:
        size = PIECES[piece_id].size
        if x + size[0] > 60.0:
            x, z, row_depth = 0.0, z - row_depth - 4.0, 0.0
        placed[piece_id] = (x + size[0] / 2, size[1] / 2, z - size[2] / 2)
        x += size[0] + 3.0
        row_depth = max(row_depth, size[2])
    for piece_id, centre in placed.items():
        empty = bpy.data.objects.new(f"kit.{piece_id}", None)
        empty.location = b(*centre)
        bpy.data.collections[piece_id].objects.link(empty)
        for obj in bpy.data.collections[piece_id].objects:
            if obj is not empty:
                obj.parent = empty


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    preview = next((a.split("=", 1)[1] for a in args if a.startswith("--preview=")), None)
    only = next((a.split("=", 1)[1].split(",") for a in args if a.startswith("--only=")), None)
    piece_ids = [p for p in PIECES if only is None or p in only]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = {name: make_material(name, *values) for name, values in SURFACES.items()}
    builder = Builder(materials)
    for piece_id in piece_ids:
        PIECES[piece_id].build(builder, piece_id, PIECES[piece_id].size)
    for landmark, members in LANDMARKS.items():
        group = builder.collection(landmark)
        for piece_id in members:
            if piece_id in piece_ids:
                bpy.context.scene.collection.children.unlink(bpy.data.collections[piece_id])
                group.children.link(bpy.data.collections[piece_id])
    lay_out(piece_ids)
    if preview:
        render_preview(preview)
        return
    if only is None:
        BLEND.parent.mkdir(parents=True, exist_ok=True)
        # The scene and what it uses, without the window manager, which would
        # keep the machine's last file browser folder.
        bpy.data.libraries.write(str(BLEND), {bpy.context.scene}, compress=True)
        print(f"saved {BLEND}")

    cutter = Cutter()
    placeholder = cutter.operand.data
    exports = bpy.data.collections.new("export")
    bpy.context.scene.collection.children.link(exports)
    cube_seconds = 0.0
    for piece_id in piece_ids:
        slots = slots_of(piece_id, materials)
        mesh = joined_mesh(piece_id, slots)
        # The cube pass cuts the same mesh; exporting the whole piece frees it.
        source = mesh.copy()
        whole_triangles = triangles(mesh)
        fragments = fragments_of(piece_id, mesh, slots, cutter)
        fragment_triangles = 0
        for bm in fragments:
            bm.faces.ensure_lookup_table()
            fragment_triangles += sum(len(f.verts) - 2 for f in bm.faces)
        cutter.set_piece(placeholder, [])
        extents = export_piece(piece_id, mesh, fragments, slots, exports)
        small = sum(1 for e in extents if e < 1.0)
        print(f"{piece_id}: {whole_triangles} triangles whole, {len(extents)} fragments "
              f"({fragment_triangles} triangles), {small} under 1 m; extents "
              + " ".join(f"{e:.2f}" for e in sorted(extents)))

        started = time.perf_counter()
        cube_slots = slots + [materials["cut"]]
        surface = SurfaceNormals(source)
        cubes = cubes_of(piece_id, source, cube_slots, cutter)
        cutter.set_piece(placeholder, [])
        bpy.data.meshes.remove(source)
        cube_triangles, missed = export_cubes(piece_id, cubes, cube_slots, exports, surface)
        seconds = time.perf_counter() - started
        cube_seconds += seconds
        print(f"{piece_id}: {len(cubes)} cubes ({cube_triangles} triangles), cut in {seconds:.1f} s; "
              f"{missed} corners kept their own normal")
    print(f"kit: cut into cubes in {cube_seconds:.1f} s")


main()
