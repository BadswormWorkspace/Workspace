"""Look study for Scrap Arena M2, made on 2026-12-26 when the owner reopened the
look: a vehicle of the Mad Max / Carmageddon kind and a mech in a corner of the
industrial district, rendered with three cel shading styles (cel-ink,
cel-soft, cel-wasteland) and once semi-realistic for comparison. The owner
chose cel-wasteland; its render is workspace/2026-12-25_scrap-arena/references/
m2-look-wasteland.png. A study, not game code: the models are quick sketches.

blender -b --factory-startup -P cel_study.py -- <output folder> [--small] [variant ...]
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = Path(ARGS[0])
SMALL = "--small" in ARGS
ONLY = [a for a in ARGS[1:] if not a.startswith("--")]


def lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# --- Geometry -----------------------------------------------------------------

PARTS = []  # (object, slot, pattern seed)
AXIS = {"z": Matrix.Identity(4), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X")}


def box(lo, hi, bm=None):
    bm = bm or bmesh.new()
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r["verts"]:
        v.co = Vector(lo[i] + (v.co[i] + 0.5) * (hi[i] - lo[i]) for i in range(3))
    return bm


def obox(center, size, rot, bm=None):
    bm = bm or bmesh.new()
    r = bmesh.ops.create_cube(bm, size=1.0)
    m = Matrix.Translation(center) @ rot @ Matrix.Diagonal((*size, 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=r["verts"])
    return bm


def cyl(center, axis, radius, depth, seg=24, bm=None, radius2=None):
    bm = bm or bmesh.new()
    r = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=radius,
                              radius2=radius if radius2 is None else radius2, depth=depth)
    rot = AXIS[axis] if isinstance(axis, str) else axis
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ rot, verts=r["verts"])
    return bm


def along(p0, p1):
    d = Vector(p1) - Vector(p0)
    return d.length, Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()


def tube(p0, p1, r, seg=12, bm=None):
    length, rot = along(p0, p1)
    return cyl((Vector(p0) + Vector(p1)) / 2, rot, r, length, seg, bm)


def beam(p0, p1, sx, sy, bm=None, twist=0.0):
    length, rot = along(p0, p1)
    return obox((Vector(p0) + Vector(p1)) / 2, (sx, sy, length), rot @ Matrix.Rotation(twist, 4, "Z"), bm)


def part(slot, bm, bevel=0.0, seed=0):
    mesh = bpy.data.meshes.new(slot)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = False
    obj = bpy.data.objects.new(slot, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    mesh.materials.append(None)
    mesh.materials.append(None)
    PARTS.append((obj, slot, seed))
    return obj


def bolts(points, axis, slot="steel", r=0.03, h=0.025):
    bm = bmesh.new()
    for p in points:
        cyl(Vector(p), axis, r, h, seg=6, bm=bm)
    part(slot, bm)


def wheel(c, s):
    part("rubber", cyl(c, "y", 0.58, 0.52, seg=40), 0.03)
    tread = bmesh.new()
    for i in range(24):
        a = i * 2 * math.pi / 24
        rotm = Matrix.Rotation(a, 4, "Y")
        for row in (-1, 1):
            off = 0.13 * row + (0.04 if i % 2 else -0.04)
            p = c + Vector((0, off, 0)) + rotm @ Vector((0.585, 0, 0))
            obox(p, (0.09, 0.2, 0.13), rotm, tread)
    part("rubber", tread, 0.015)
    part("steel", cyl(c + Vector((0, s * 0.16, 0)), "y", 0.34, 0.24, seg=10), 0.02, seed=3)
    bolts([c + Vector((0.22 * math.cos(a), s * 0.29, 0.22 * math.sin(a))) for a in [i * math.pi / 3 for i in range(6)]], "y")
    # Hub spike, pointing out of the wheel.
    part("chrome", cyl(c + Vector((0, s * 0.45, 0)), AXIS["y"] if s > 0 else Matrix.Rotation(math.pi / 2, 4, "X"),
                       0.09, 0.42, seg=12, radius2=0.0))


def vehicle():
    # Frame and tub.
    for s in (-1, 1):
        part("steel", box((-2.35, s * 0.62 - 0.1, 0.42), (2.25, s * 0.62 + 0.1, 0.62)), 0.02, seed=1)
    part("paint", box((-2.25, -0.92, 0.62), (0.62, 0.92, 1.25)), 0.04, seed=2)
    part("paint2", box((0.6, -0.8, 0.66), (2.15, 0.8, 1.1)), 0.05, seed=4)
    # Supercharger through the bonnet.
    part("chrome", box((1.0, -0.26, 1.1), (1.6, 0.26, 1.38)), 0.03)
    part("steel", box((1.05, -0.3, 1.38), (1.55, 0.3, 1.6)), 0.03, seed=5)
    for x in (1.15, 1.3, 1.45):
        part("chrome", cyl(Vector((x, 0, 1.6)), "z", 0.1, 0.16, seg=16), 0.0)
    part("chrome", cyl(Vector((1.66, 0, 1.25)), "x", 0.14, 0.08, seg=20))
    # Headers and side pipes.
    for s in (-1, 1):
        for i in range(4):
            x = 0.85 + i * 0.27
            part("chrome", tube((x, s * 0.78, 0.98), (x - 0.12, s * 1.0, 0.8), 0.045))
        part("chrome", cyl(Vector((0.15, s * 1.0, 0.78)), "x", 0.075, 1.75, seg=16))
        part("steel", cyl(Vector((-0.75, s * 1.0, 0.78)), "x", 0.09, 0.06, seg=16), seed=6)
        # Stacks behind the cab.
        part("chrome", tube((-1.05, s * 0.55, 1.25), (-1.12, s * 0.55, 2.75), 0.08, seg=16))
    # Cab.
    part("paint", box((-0.98, -0.74, 1.25), (0.28, 0.74, 1.98)), 0.03, seed=7)
    rot = Matrix.Rotation(math.radians(-32), 4, "Y")
    part("glass", obox(Vector((0.37, 0, 1.6)), (0.04, 1.3, 0.72), rot))
    n = rot @ Vector((1, 0, 0))
    bars = bmesh.new()
    for i in range(6):
        obox(Vector((0.37, -0.55 + i * 0.22, 1.6)) + n * 0.06, (0.03, 0.035, 0.8), rot, bars)
    obox(Vector((0.37, 0, 1.6)) + n * 0.07, (0.03, 1.36, 0.05), rot, bars)
    part("steel", bars, seed=8)
    for s in (-1, 1):
        part("glass", box((-0.82, s * 0.735 - 0.012, 1.5), (0.1, s * 0.735 + 0.012, 1.86)))
        slats = bmesh.new()
        for i in range(5):
            z = 1.53 + i * 0.075
            box((-0.84, s * 0.75 - 0.012, z), (0.12, s * 0.75 + 0.012, z + 0.03), slats)
        part("steel", slats, seed=9)
    part("rust", obox(Vector((-0.35, 0, 2.0)), (1.25, 1.42, 0.05), Matrix.Rotation(math.radians(2.5), 4, "X")), 0.01, seed=10)
    # Roll cage.
    posts = [(-0.92, -0.68), (0.2, -0.68), (-0.92, 0.68), (0.2, 0.68)]
    cage = bmesh.new()
    for x, y in posts:
        tube((x, y, 1.98), (x, y, 2.42), 0.045, bm=cage)
    for a, b in ((0, 1), (2, 3), (0, 2), (1, 3)):
        tube((*posts[a], 2.42), (*posts[b], 2.42), 0.045, bm=cage)
    tube((-0.92, -0.68, 2.42), (-0.92, 0.68, 1.98), 0.04, bm=cage)
    tube((-0.92, 0.68, 2.42), (-0.92, -0.68, 1.98), 0.04, bm=cage)
    part("steel", cage, seed=11)
    lights = bmesh.new()
    for y in (-0.45, -0.15, 0.15, 0.45):
        cyl(Vector((0.24, y, 2.5)), "x", 0.07, 0.1, seg=12, bm=lights)
    part("chrome", lights)
    # Gun on the cage.
    part("steel", cyl(Vector((-0.4, 0, 2.47)), "z", 0.3, 0.08, seg=24), 0.01, seed=12)
    part("paint2", box((-0.62, -0.22, 2.5), (-0.05, 0.22, 2.78)), 0.03, seed=13)
    for y in (-0.08, 0.08):
        part("steel", cyl(Vector((0.55, y, 2.66)), "x", 0.045, 1.2, seg=12), seed=14)
    part("steel", box((-0.05, -0.17, 2.56), (0.2, 0.17, 2.76)), 0.02, seed=15)
    part("rust", obox(Vector((0.0, 0, 2.72)), (0.05, 0.62, 0.38), Matrix.Rotation(math.radians(-15), 4, "Y")), 0.01, seed=16)
    part("hazard_y", box((-0.55, 0.23, 2.52), (-0.25, 0.4, 2.7)), 0.02)
    # Plough with spikes and hazard stripes.
    prot = Matrix.Rotation(math.radians(-38), 4, "Y")
    centre = Vector((2.5, 0, 0.66))
    part("steel", obox(centre, (0.09, 2.1, 0.78), prot), 0.02, seed=17)
    pn = prot @ Vector((1, 0, 0))
    pu = prot @ Vector((0, 0, 1))
    stripes_y, stripes_k = bmesh.new(), bmesh.new()
    for i in range(9):
        y = -0.92 + i * 0.23
        obox(centre + pn * 0.05 + Vector((0, y, 0)), (0.015, 0.115, 0.76), prot @ Matrix.Rotation(math.radians(35), 4, "X"),
             stripes_y if i % 2 == 0 else stripes_k)
    part("hazard_y", stripes_y)
    part("hazard_k", stripes_k)
    spikes = bmesh.new()
    for y in (-0.8, -0.4, 0.0, 0.4, 0.8):
        for dz in (-0.2, 0.2):
            p = centre + pu * dz + pn * 0.2 + Vector((0, y + (0.2 if dz > 0 else 0), 0))
            cyl(p, prot @ AXIS["x"], 0.07, 0.42, seg=8, bm=spikes, radius2=0.0)
    part("chrome", spikes)
    for s in (-1, 1):
        part("steel", tube((2.15, s * 0.6, 0.6), (2.45, s * 0.7, 0.75), 0.06), seed=18)
    for s in (-1, 1):
        part("chrome", cyl(Vector((2.17, s * 0.55, 0.95)), "x", 0.12, 0.08, seg=20))
        part("glass_lit", cyl(Vector((2.215, s * 0.55, 0.95)), "x", 0.095, 0.02, seg=20))
    # Wheels, arches and suspension.
    for wx in (-1.5, 1.45):
        for s in (-1, 1):
            c = Vector((wx, s * 1.12, 0.58))
            wheel(c, s)
            slot = "rust" if (wx < 0) == (s < 0) else "paint2"
            part(slot, obox(Vector((wx, s * 1.12, 1.27)), (1.45, 0.62, 0.06), Matrix.Rotation(math.radians(-6 * s), 4, "X")),
                 0.015, seed=20 + int(wx * 2) + s)
            part(slot, obox(Vector((wx + 0.74, s * 1.12, 1.08)), (0.06, 0.62, 0.4), Matrix.Rotation(math.radians(30), 4, "Y")),
                 0.01, seed=24 + s)
            bolts([(wx + dx, s * 1.43, 1.25) for dx in (-0.55, -0.18, 0.18, 0.55)], "y", r=0.025, h=0.02)
            part("hazard_y", tube((wx, s * 0.5, 1.2), (wx, s * 0.86, 0.66), 0.085, seg=14))
            part("chrome", tube((wx, s * 0.5, 1.2), (wx, s * 0.86, 0.66), 0.045, seg=10))
            part("steel", tube((wx - 0.3, s * 0.55, 0.55), (wx, s * 0.88, 0.58), 0.04), seed=26)
            part("steel", tube((wx + 0.3, s * 0.55, 0.55), (wx, s * 0.88, 0.58), 0.04), seed=27)
    # Welded patches on the tub.
    for i, (x, z, w, h, a) in enumerate([(-1.9, 0.95, 0.5, 0.42, 4), (-1.35, 1.0, 0.45, 0.36, -6), (-0.6, 0.86, 0.55, 0.3, 3),
                                          (0.25, 0.92, 0.42, 0.38, -3)]):
        for s in (-1, 1):
            slot = ("rust", "paint2", "steel", "rust")[(i + (s > 0)) % 4]
            part(slot, obox(Vector((x, s * 0.935, z)), (w, 0.025, h), Matrix.Rotation(math.radians(a * s), 4, "Y")),
                 0.006, seed=30 + i * 2 + s)
            bolts([(x + dx, s * 0.955, z + dz) for dx in (-w / 2 + 0.05, w / 2 - 0.05) for dz in (-h / 2 + 0.05, h / 2 - 0.05)], "y",
                  r=0.022, h=0.02)
    # Rear: spare, cans and drums.
    part("rubber", cyl(Vector((-2.42, 0, 1.15)), "x", 0.45, 0.28, seg=32), 0.02)
    part("steel", cyl(Vector((-2.48, 0, 1.15)), "x", 0.25, 0.2, seg=10), 0.01, seed=40)
    for s in (-1, 1):
        part("paint3", box((-2.42, s * 0.62 - 0.2, 0.7), (-2.28, s * 0.62 + 0.2, 1.2)), 0.02, seed=41 + s)
    for x, y in ((-1.55, -0.42), (-1.55, 0.42), (-1.95, 0.0)):
        part("drum", cyl(Vector((x, y, 1.55)), "z", 0.27, 0.6, seg=24), 0.01, seed=45)
        part("steel", cyl(Vector((x, y, 1.42)), "z", 0.275, 0.03, seg=24), seed=46)
        part("steel", cyl(Vector((x, y, 1.68)), "z", 0.275, 0.03, seg=24), seed=47)


def mech(origin):
    o = Vector(origin)

    def P(x, y, z):
        return o + Vector((x, y, z))
    for s in (-1, 1):
        hip, knee, ankle = P(0.0, s * 0.62, 2.3), P(0.55, s * 0.72, 1.45), P(-0.2, s * 0.72, 0.42)
        part("mech", beam(hip, knee, 0.42, 0.34), 0.04, seed=50 + s)
        part("mech_dark", beam(knee, ankle, 0.3, 0.3), 0.03, seed=52 + s)
        part("rust", beam(knee + Vector((0.12, 0, -0.05)), ankle + Vector((0.12, 0, 0.35)), 0.06, 0.36), 0.01, seed=54 + s)
        part("chrome", tube(hip + Vector((-0.25, 0, -0.2)), ankle + Vector((-0.2, 0, 0.3)), 0.04))
        part("steel", tube(hip + Vector((-0.28, 0, -0.18)), (hip + ankle) / 2 + Vector((-0.3, 0, 0)), 0.075), seed=56)
        part("steel", cyl(knee, "y", 0.2, 0.5, seg=20), 0.01, seed=57)
        part("steel", cyl(ankle, "y", 0.16, 0.42, seg=16), 0.01, seed=58)
        foot = bmesh.new()
        box((-0.55, -0.28, 0.0), (0.2, 0.28, 0.22), foot)
        part("mech_dark", foot, 0.03, seed=59)
        obj = PARTS[-1][0]
        obj.location = P(-0.2, s * 0.72, 0.0)
        for dy in (-0.2, 0.0, 0.2):
            part("steel", beam(P(0.0, s * 0.72 + dy, 0.12), P(0.62, s * 0.72 + dy * 1.4, 0.02), 0.14, 0.12), 0.02, seed=60)
    part("steel", box(P(-0.4, -0.75, 2.1), P(0.4, 0.75, 2.5)), 0.03, seed=61)
    # Body.
    part("mech", box(P(-0.75, -0.72, 2.45), P(0.55, 0.72, 3.45)), 0.06, seed=62)
    rot = Matrix.Rotation(math.radians(-35), 4, "Y")
    part("mech", obox(P(0.72, 0, 3.05), (0.1, 1.2, 0.8), rot), 0.03, seed=63)
    part("glass_lit", obox(P(0.79, 0, 3.12), (0.02, 0.8, 0.1), rot))
    part("hazard_k", obox(P(0.79, 0, 2.86), (0.02, 1.0, 0.08), rot))
    for s in (-1, 1):
        part("rust", box(P(-0.7, s * 0.72, 2.55), P(0.4, s * 0.76, 3.3)), 0.01, seed=64 + s)
        bolts([P(x, s * 0.775, z) for x in (-0.6, -0.15, 0.3) for z in (2.65, 3.2)], "y", r=0.025, h=0.02)
    for y in (-0.35, 0.35):
        part("chrome", tube(P(-0.85, y, 2.9), P(-0.9, y, 3.95), 0.07))
    part("steel", tube(P(-0.4, 0.5, 3.45), P(-0.45, 0.5, 4.2), 0.015, seg=6), seed=66)
    # Right arm: rotary cannon, towards the camera.
    sh = P(0.0, -0.95, 3.15)
    part("steel", cyl(sh, "y", 0.3, 0.32, seg=20), 0.02, seed=67)
    part("mech", beam(sh, P(0.25, -1.05, 2.55), 0.32, 0.32), 0.03, seed=68)
    gun_c = P(0.75, -1.05, 2.5)
    part("mech_dark", cyl(gun_c, "x", 0.24, 0.8, seg=20), 0.02, seed=69)
    bm = bmesh.new()
    for i in range(6):
        a = i * math.pi / 3
        cyl(gun_c + Vector((0.95, 0.1 * math.cos(a), 0.1 * math.sin(a))), "x", 0.035, 1.1, seg=8, bm=bm)
    part("steel", bm, seed=70)
    part("steel", cyl(gun_c + Vector((1.35, 0, 0)), "x", 0.17, 0.06, seg=16), seed=71)
    part("drum", cyl(P(0.4, -1.4, 2.55), "y", 0.3, 0.28, seg=24), 0.02, seed=72)
    # Left arm: a buzzsaw.
    sh = P(0.0, 0.95, 3.15)
    part("steel", cyl(sh, "y", 0.3, 0.32, seg=20), 0.02, seed=73)
    part("mech", beam(sh, P(0.35, 1.1, 2.45), 0.3, 0.3), 0.03, seed=74)
    part("mech_dark", beam(P(0.35, 1.1, 2.45), P(1.1, 1.1, 2.3), 0.22, 0.22), 0.02, seed=75)
    saw_c = P(1.35, 1.18, 2.3)
    part("chrome", cyl(saw_c, "y", 0.62, 0.04, seg=48), 0.0)
    teeth = bmesh.new()
    for i in range(28):
        a = i * 2 * math.pi / 28
        rotm = Matrix.Rotation(a, 4, "Y")
        obox(saw_c + rotm @ Vector((0.64, 0, 0)), (0.09, 0.03, 0.06), rotm @ Matrix.Rotation(math.radians(30), 4, "Y"), teeth)
    part("steel", teeth, seed=76)
    part("hazard_y", cyl(saw_c + Vector((0, 0.04, 0)), "y", 0.16, 0.06, seg=16))
    # Missile pod on the left shoulder.
    part("mech_dark", box(P(-0.5, 0.35, 3.45), P(0.3, 0.85, 3.85)), 0.03, seed=77)
    caps = bmesh.new()
    for y in (0.47, 0.6, 0.73):
        for z in (3.56, 3.74):
            cyl(P(0.31, y, z), "x", 0.045, 0.02, seg=10, bm=caps)
    part("accent", caps)


def setting():
    part("ground", box((-60, -60, -0.1), (60, 60, 0.0)), seed=80)
    lines = bmesh.new()
    for i in range(6):
        box((-12 + i * 4.2, -5.2, 0.0), (-10.2 + i * 4.2, -5.0, 0.006), lines)
    part("paint_line", lines)
    # Warehouse wall behind.
    part("concrete", box((-22, 11, 0), (14, 12, 8)), 0.0, seed=81)
    win = bmesh.new()
    for i in range(8):
        x = -19 + i * 4.2
        box((x, 10.98, 4.2), (x + 2.6, 11.0, 6.6), win)
    part("glass", win)
    frames = bmesh.new()
    for i in range(8):
        x = -19 + i * 4.2
        for k in range(1, 4):
            box((x + k * 0.65 - 0.03, 10.95, 4.2), (x + k * 0.65 + 0.03, 10.99, 6.6), frames)
        box((x, 10.95, 5.37), (x + 2.6, 10.99, 5.43), frames)
    part("steel", frames, seed=82)
    part("steel", box((-14, 7.5, 7.6), (6, 11, 7.8)), 0.02, seed=83)
    for x in (-13.5, -4, 5.5):
        part("steel", box((x - 0.15, 7.6, 0), (x + 0.15, 7.9, 7.6)), 0.01, seed=84)
    part("hazard_y", box((-12, 10.9, 0), (-8, 10.95, 3.5)))
    part("hazard_k", box((-11.6, 10.88, 0.4), (-8.4, 10.92, 3.1)))
    # Container.
    cont = Vector((-8.5, 5.5, 0))
    part("container", box(cont + Vector((-3, -1.2, 0)), cont + Vector((3, 1.2, 2.6))), 0.02, seed=85)
    ribs = bmesh.new()
    for i in range(20):
        x = -2.85 + i * 0.3
        box(cont + Vector((x, -1.24, 0.1)), cont + Vector((x + 0.12, 1.24, 2.5)), ribs)
    part("container", ribs, seed=86)
    # Jersey barriers and drums.
    for i, (x, y, a) in enumerate([(4.8, 2.2, 20), (6.6, 3.0, 25), (8.2, 4.1, 40)]):
        bm = bmesh.new()
        r = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=4, radius1=0.42, radius2=0.12, depth=0.85)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, 0.425)) @ Matrix.Rotation(math.radians(a + 45), 4, "Z")
                            @ Matrix.Diagonal((2.6, 0.55, 1.0, 1.0)), verts=r["verts"])
        part("concrete", bm, 0.02, seed=87 + i)
    for i, (x, y) in enumerate([(6.2, 0.4), (6.8, 1.0), (5.7, 1.1), (7.0, 0.2)]):
        part("drum" if i % 2 else "paint3", cyl(Vector((x, y, 0.45)), "z", 0.3, 0.9, seg=24), 0.01, seed=90 + i)
    # Broken wall chunk.
    rng = [1.6, 2.3, 1.1, 2.6, 1.9, 0.8, 1.4]
    for i, h in enumerate(rng):
        part("brick", box((-6.5 + i * 0.55, -3.0, 0), (-5.95 + i * 0.55, -2.6, h)), 0.01, seed=95 + i)


# --- Palette ------------------------------------------------------------------

PAL = {
    "paint": (0.55, 0.16, 0.10), "paint2": (0.78, 0.64, 0.38), "paint3": (0.25, 0.36, 0.30),
    "rust": (0.48, 0.24, 0.10), "steel": (0.34, 0.34, 0.35), "chrome": (0.78, 0.78, 0.80),
    "rubber": (0.07, 0.07, 0.07), "glass": (0.12, 0.20, 0.24), "glass_lit": (1.0, 0.85, 0.55),
    "hazard_y": (0.95, 0.72, 0.08), "hazard_k": (0.06, 0.06, 0.06), "mech": (0.92, 0.66, 0.12),
    "mech_dark": (0.20, 0.21, 0.22), "accent": (0.85, 0.12, 0.08), "drum": (0.20, 0.32, 0.55),
    "ground": (0.30, 0.29, 0.27), "paint_line": (0.85, 0.75, 0.3), "concrete": (0.58, 0.56, 0.52),
    "container": (0.16, 0.42, 0.45), "brick": (0.55, 0.27, 0.18),
}
# How rusty and chipped each slot is drawn: (rust coverage, chips).
WEAR = {"paint": (0.45, 0.5), "paint2": (0.35, 0.6), "paint3": (0.4, 0.5), "rust": (0.9, 0.2), "steel": (0.25, 0.2),
        "mech": (0.2, 0.6), "mech_dark": (0.15, 0.3), "drum": (0.4, 0.3), "container": (0.45, 0.3),
        "ground": (0.0, 0.0), "concrete": (0.0, 0.0), "brick": (0.0, 0.0)}
METAL = {"chrome": 1.0, "steel": 0.5, "glass": 0.8, "glass_lit": 0.0}

STYLES = {
    # Comic book: hard bands, thick black ink, flat stains.
    "cel-ink": dict(bands=[(0.0, 0.0), (0.22, 0.5), (0.55, 1.0)], interp="CONSTANT", shadow=(0.30, 0.28, 0.40),
                    ink=(0.015, 0.012, 0.012), ink_w=0.032, wear=1.0, rim=0.0, fog=None, spec=0.55,
                    sky=((0.98, 0.88, 0.66), (0.50, 0.70, 0.92)), sun=(1.0, 0.97, 0.9), ambient=0.16, fog_col=None),
    # Anime mech: two soft bands, thin lines, rim light, clean paint.
    "cel-soft": dict(bands=[(0.30, 0.0), (0.36, 1.0)], interp="LINEAR", shadow=(0.45, 0.50, 0.72),
                     ink=(0.08, 0.08, 0.13), ink_w=0.013, wear=0.35, rim=0.55, fog=(40.0, 160.0, 0.35), spec=0.8,
                     sky=((0.86, 0.92, 0.98), (0.32, 0.55, 0.92)), sun=(1.0, 1.0, 1.0), ambient=0.14,
                     fog_col=(0.80, 0.88, 0.97)),
    # Wasteland: three bands, warm light and purple shadows, heavy rust, dust haze.
    "cel-wasteland": dict(bands=[(0.0, 0.0), (0.2, 0.45), (0.5, 1.0)], interp="CONSTANT", shadow=(0.38, 0.26, 0.42),
                          ink=(0.11, 0.06, 0.04), ink_w=0.022, wear=1.4, rim=0.25, fog=(12.0, 70.0, 0.6), spec=0.4,
                          sky=((0.98, 0.72, 0.42), (0.85, 0.52, 0.35)), sun=(1.0, 0.86, 0.62), ambient=0.18,
                          fog_col=(0.93, 0.70, 0.48)),
}


def socket(sockets, identifier):
    return next(s for s in sockets if s.identifier == identifier)


class Graph:
    def __init__(self, material):
        self.nt = material.node_tree
        self.n, self.l = self.nt.nodes, self.nt.links

    def new(self, kind, **inputs):
        node = self.n.new(kind)
        for k, v in inputs.items():
            node.inputs[k].default_value = v
        return node

    def link(self, a, b):
        self.l.new(a, b)

    def mix(self, fac, a, b, blend="MIX"):
        x = self.n.new("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = blend
        x.clamp_result = False
        for ident, v in (("Factor_Float", fac), ("A_Color", a), ("B_Color", b)):
            s = socket(x.inputs, ident)
            if isinstance(v, (int, float)):
                s.default_value = float(v) if ident == "Factor_Float" else (float(v),) * 3 + (1.0,)
            elif isinstance(v, tuple):
                s.default_value = v if len(v) == 4 else (*v, 1.0)
            else:
                self.link(v, s)
        return socket(x.outputs, "Result_Color")

    def ramp(self, src, stops, interp="CONSTANT"):
        r = self.n.new("ShaderNodeValToRGB")
        r.color_ramp.interpolation = interp
        els = r.color_ramp.elements
        while len(els) < len(stops):
            els.new(0.5)
        for el, (pos, val) in zip(els, stops):
            el.position = pos
            el.color = val if isinstance(val, tuple) else (val, val, val, 1.0)
        self.link(src, r.inputs["Fac"])
        return r.outputs["Color"]

    def noise(self, vec, scale, detail=4.0, rough=0.6):
        t = self.new("ShaderNodeTexNoise")
        t.inputs["Scale"].default_value = scale
        t.inputs["Detail"].default_value = detail
        t.inputs["Roughness"].default_value = rough
        self.link(vec, t.inputs["Vector"])
        return t.outputs["Fac"]


def base_colour(g, slot, seed, wear_scale, flat):
    """The slot's colour with rust patches, chipped paint and grime as hard-edged shapes."""
    col = (*lin(PAL[slot]), 1.0)
    rust_amt, chips = WEAR.get(slot, (0.0, 0.0))
    tc = g.new("ShaderNodeTexCoord")
    mp = g.new("ShaderNodeMapping")
    mp.inputs["Location"].default_value = (seed * 3.1, seed * 1.7, seed * 0.9)
    g.link(tc.outputs["Object"], mp.inputs["Vector"])
    vec = mp.outputs["Vector"]
    out = col
    interp = "CONSTANT" if flat else "LINEAR"
    w = 0.0 if flat else 0.03
    if slot in ("ground", "concrete", "brick"):
        dirt = g.ramp(g.noise(vec, 0.35 if slot == "ground" else 0.9, 6), [(0.5, 0.0), (0.5 + w, 1.0)], interp)
        light = tuple(min(1.0, c * (1.22 if slot == 'ground' else 1.08) + 0.01) for c in col[:3])
        out = g.mix(dirt, out, light)
        if slot == "ground":
            cracks = g.ramp(g.noise(vec, 2.2, 8, 0.5), [(0.0, 1.0), (0.47, 1.0), (0.475, 0.0), (0.485, 0.0), (0.49, 1.0)], "CONSTANT")
            out = g.mix(cracks, (*[c * 0.5 for c in col[:3]], 1.0), out)
        return out
    if rust_amt * wear_scale > 0:
        t = 0.66 - min(rust_amt * wear_scale, 1.2) * 0.2
        mask = g.ramp(g.noise(vec, 2.4, 8), [(t, 0.0), (t + w, 1.0)], interp)
        rust_dark = (*lin((0.32, 0.13, 0.05)), 1.0)
        rust_light = (*lin((0.62, 0.32, 0.12)), 1.0)
        rust = g.mix(g.ramp(g.noise(vec, 9, 4), [(0.5, 0.0), (0.5 + w, 1.0)], interp), rust_dark, rust_light)
        out = g.mix(mask, out, rust)
    if chips * wear_scale > 0:
        t = 0.72 - min(chips * wear_scale, 1.0) * 0.06
        mask = g.ramp(g.noise(vec, 16, 5, 0.7), [(t, 0.0), (t + w * 0.5, 1.0)], interp)
        out = g.mix(mask, out, (*lin((0.62, 0.62, 0.6)), 1.0))
    # Dirt kicked up low down.
    geo = g.new("ShaderNodeNewGeometry")
    sep = g.new("ShaderNodeSeparateXYZ")
    g.link(geo.outputs["Position"], sep.inputs["Vector"])
    edge = g.new("ShaderNodeMath", )
    edge.operation = "ADD"
    g.link(sep.outputs["Z"], edge.inputs[0])
    g.link(g.noise(vec, 3, 2), edge.inputs[1])
    low = g.ramp(edge.outputs[0], [(0.0, 1.0), (0.95, 1.0), (0.95 + w, 0.0)], interp)
    amount = g.new("ShaderNodeMath")
    amount.operation = "MULTIPLY"
    g.link(low, amount.inputs[0])
    amount.inputs[1].default_value = 0.55 * min(wear_scale, 1.0)
    out = g.mix(amount.outputs[0], out, (*lin((0.42, 0.34, 0.24)), 1.0))
    return out


def toon(slot, seed, st):
    m = bpy.data.materials.new(f"toon_{slot}_{seed}")
    g = Graph(m)
    for node in list(g.n):
        if node.type != "OUTPUT_MATERIAL":
            g.n.remove(node)
    out = next(node for node in g.n if node.type == "OUTPUT_MATERIAL")
    flat = st["interp"] == "CONSTANT"
    base = base_colour(g, slot, seed, st["wear"], flat)
    if slot == "glass_lit":
        em = g.new("ShaderNodeEmission")
        g.link(g.mix(1.0, base, (1, 1, 1, 1), "MULTIPLY"), em.inputs["Color"])
        em.inputs["Strength"].default_value = 1.0
        g.link(em.outputs[0], out.inputs["Surface"])
        return m
    diff = g.new("ShaderNodeBsdfDiffuse")
    diff.inputs["Color"].default_value = (1, 1, 1, 1)
    s2r = g.new("ShaderNodeShaderToRGB")
    g.link(diff.outputs[0], s2r.inputs[0])
    bw = g.new("ShaderNodeRGBToBW")
    g.link(s2r.outputs["Color"], bw.inputs[0])
    lit = g.ramp(bw.outputs[0], st["bands"], st["interp"])
    shadow = g.mix(1.0, base, (*st["shadow"], 1.0), "MULTIPLY")
    col = g.mix(lit, shadow, g.mix(1.0, base, (*st["sun"], 1.0), "MULTIPLY"))
    # A hard highlight on metal.
    metal = METAL.get(slot, 0.15)
    if metal > 0.0:
        gl = g.new("ShaderNodeBsdfGlossy")
        gl.inputs["Roughness"].default_value = 0.22
        s2 = g.new("ShaderNodeShaderToRGB")
        g.link(gl.outputs[0], s2.inputs[0])
        bw2 = g.new("ShaderNodeRGBToBW")
        g.link(s2.outputs["Color"], bw2.inputs[0])
        hi = g.ramp(bw2.outputs[0], [(0.0, 0.0), (0.55, st["spec"] * metal)], "CONSTANT")
        col = g.mix(hi, col, (1.0, 0.98, 0.92, 1.0))
    if st["rim"] > 0.0:
        lw = g.new("ShaderNodeLayerWeight")
        lw.inputs["Blend"].default_value = 0.35
        rim = g.ramp(lw.outputs["Facing"], [(0.0, 0.0), (0.72, st["rim"])], "CONSTANT")
        rim_lit = g.mix(1.0, rim, lit, "MULTIPLY")
        col = g.mix(rim_lit, col, (*st["sky"][0], 1.0))
    if st["fog"]:
        near, far, amount = st["fog"]
        cam = g.new("ShaderNodeCameraData")
        mr = g.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = near
        mr.inputs["From Max"].default_value = far
        mr.inputs["To Max"].default_value = amount
        g.link(cam.outputs["View Distance"], mr.inputs["Value"])
        col = g.mix(mr.outputs["Result"], col, (*lin(st["fog_col"]), 1.0))
    em = g.new("ShaderNodeEmission")
    g.link(col, em.inputs["Color"])
    g.link(em.outputs[0], out.inputs["Surface"])
    return m


def ink_material(colour):
    m = bpy.data.materials.new("ink")
    g = Graph(m)
    for node in list(g.n):
        if node.type != "OUTPUT_MATERIAL":
            g.n.remove(node)
    out = next(node for node in g.n if node.type == "OUTPUT_MATERIAL")
    em = g.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*colour, 1.0)
    g.link(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = True
    return m


def pbr(slot, seed):
    m = bpy.data.materials.new(f"pbr_{slot}_{seed}")
    g = Graph(m)
    p = next(node for node in g.n if node.type == "BSDF_PRINCIPLED")
    base = base_colour(g, slot, seed, 1.0, False)
    g.link(base, p.inputs["Base Color"])
    p.inputs["Metallic"].default_value = {"chrome": 1.0, "steel": 0.6}.get(slot, 0.05)
    p.inputs["Roughness"].default_value = {"chrome": 0.18, "steel": 0.45, "glass": 0.08, "rubber": 0.9}.get(slot, 0.62)
    if slot == "glass_lit":
        p.inputs["Emission Color"].default_value = (*lin(PAL[slot]), 1.0)
        p.inputs["Emission Strength"].default_value = 6.0
    return m


# --- Scene --------------------------------------------------------------------

def world_for(sky, ambient, strength_sky=1.0):
    world = bpy.data.worlds.new("world")
    g = Graph(world)
    for node in list(g.n):
        if node.type != "OUTPUT_WORLD":
            g.n.remove(node)
    out = next(node for node in g.n if node.type == "OUTPUT_WORLD")
    tc = g.new("ShaderNodeTexCoord")
    sep = g.new("ShaderNodeSeparateXYZ")
    g.link(tc.outputs["Generated"], sep.inputs["Vector"])
    grad = g.ramp(sep.outputs["Z"], [(0.0, (*lin(sky[0]), 1.0)), (0.45, (*lin(sky[1]), 1.0))], "LINEAR")
    bg_sky = g.new("ShaderNodeBackground")
    g.link(grad, bg_sky.inputs["Color"])
    bg_sky.inputs["Strength"].default_value = strength_sky
    bg_amb = g.new("ShaderNodeBackground")
    bg_amb.inputs["Color"].default_value = (1, 1, 1, 1)
    bg_amb.inputs["Strength"].default_value = ambient
    lp = g.new("ShaderNodeLightPath")
    mx = g.new("ShaderNodeMixShader")
    g.link(lp.outputs["Is Camera Ray"], mx.inputs[0])
    g.link(bg_amb.outputs[0], mx.inputs[1])
    g.link(bg_sky.outputs[0], mx.inputs[2])
    g.link(mx.outputs[0], out.inputs["Surface"])
    return world


def scene_setup():
    scene = bpy.context.scene
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    scene.render.resolution_x = 640 if SMALL else 1600
    scene.render.resolution_y = 400 if SMALL else 1000
    scene.render.image_settings.file_format = "PNG"
    try:
        scene.eevee.taa_render_samples = 8 if SMALL else 48
    except AttributeError:
        pass
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.angle = math.radians(0.6)
    sun = bpy.data.objects.new("sun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = Vector((0.55, -0.9, 1.25)).to_track_quat("Z", "Y").to_euler()
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 32
    cam_data.clip_end = 300
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((7.0, -6.2, 2.35))
    cam.rotation_euler = (Vector((-0.3, 1.5, 1.55)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    return scene, sun_data


def outlines(width):
    for obj, slot, _ in PARTS:
        mod = obj.modifiers.get("ink") or obj.modifiers.new("ink", "SOLIDIFY")
        dims = sorted(obj.dimensions)
        small = dims[2] < 0.2
        mod.thickness = 0.006 if small else width
        if slot in ("ground", "paint_line"):
            mod.thickness = 0.0
        mod.offset = 1.0
        mod.use_flip_normals = True
        mod.use_rim = False
        mod.material_offset = 1
        mod.show_render = mod.thickness > 0
        mod.show_viewport = mod.show_render


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene, sun = scene_setup()
    vehicle()
    mech((-0.6, 4.3, 0.0))
    setting()
    OUT.mkdir(parents=True, exist_ok=True)
    names = list(STYLES) + ["pbr-reference"]
    for name in names:
        if ONLY and name not in ONLY:
            continue
        if name in STYLES:
            st = STYLES[name]
            scene.view_settings.view_transform = "Standard"
            scene.world = world_for(st["sky"], st["ambient"])
            sun.energy = 0.85
            sun.color = (1, 1, 1)
            ink = ink_material(lin(st["ink"]))
            cache = {}
            for obj, slot, seed in PARTS:
                key = (slot, seed)
                if key not in cache:
                    cache[key] = toon(slot, seed, st)
                obj.data.materials[0] = cache[key]
                obj.data.materials[1] = ink
            outlines(st["ink_w"])
        else:
            scene.view_settings.view_transform = "AgX"
            scene.world = world_for(((0.80, 0.84, 0.88), (0.45, 0.60, 0.85)), 0.9, 1.0)
            sun.energy = 4.5
            sun.color = (1.0, 0.95, 0.88)
            cache = {}
            for obj, slot, seed in PARTS:
                key = (slot, seed)
                if key not in cache:
                    cache[key] = pbr(slot, seed)
                obj.data.materials[0] = cache[key]
                mod = obj.modifiers.get("ink")
                if mod:
                    mod.show_render = False
        scene.render.filepath = str(OUT / f"look-{name}{'-small' if SMALL else ''}.png")
        bpy.ops.render.render(write_still=True)
        print("rendered", name)


main()
