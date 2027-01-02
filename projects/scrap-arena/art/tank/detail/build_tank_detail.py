"""The enemy tank with more detail and the shared cannon reshaped (#517): a separate model for Unreal.

Runs the game's recipe (../build_tank.py) as it is, with its outputs sent to this folder and parts added after
each module's builder. The proxies are not touched, so the cubes cannot move: the layout it makes has to be the
game's tank_layout.json, and the script stops if it is not. The game's recipe, models and layout are not
written.

    blender -b --factory-startup --python-exit-code 1 -P build_tank_detail.py

It writes tank.blend and models/<module>.glb beside this file: kept in the asset store, not in Git.
"""
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
RECIPE = HERE.parent / "build_tank.py"
MADE = HERE / "tank_layout.json"
source = RECIPE.read_text(encoding="utf-8")
assert source.rstrip().endswith("\nmain()")
T = {"__file__": str(RECIPE), "__name__": "tank_recipe"}
exec(compile(source.rstrip()[:-len("main()")], str(RECIPE), "exec"), T)
T.update(MODELS=HERE / "models", LAYOUT=MADE, BLEND=HERE / "tank.blend")
b, box, cyl, prism, obox = (T[n] for n in ("b", "bm_box", "bm_cylinder", "bm_prism", "bm_oriented_box"))


def V(*v):
    return Vector(v)


def faced(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def round_between(bm, p0, p1, radius, segments=8):
    """A cylinder from one point to another, in the game's coordinates."""
    a, c = b(*p0), b(*p1)
    made = bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius, radius2=radius,
                                 depth=(c - a).length)
    turn = V(0, 0, 1).rotation_difference((c - a).normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + c) / 2) @ turn, verts=made["verts"])


def bolt(bm, at, out, radius=.028, height=.022):
    n = V(*out).normalized()
    round_between(bm, V(*at) - n * .004, V(*at) + n * height, radius, 6)


def pipe(bm, points, radius, segments=8):
    for p, q in zip(points, points[1:]):
        round_between(bm, p, q, radius, segments)


def tube(bm, points, radius, segments=12, closed=False):
    """One continuous, smooth tube through the points (game coordinates): no rings between segments."""
    pts = [b(*p) for p in points]
    n = len(pts)
    tangents = [(pts[(i + 1) % n if closed else min(i + 1, n - 1)] - pts[(i - 1) % n if closed else max(i - 1, 0)]).normalized()
                for i in range(n)]
    side = tangents[0].orthogonal().normalized()
    rings, before = [], tangents[0]
    for at, ahead in zip(pts, tangents):
        side = before.rotation_difference(ahead) @ side
        before = ahead
        other = ahead.cross(side)
        rings.append([bm.verts.new(at + (side * math.cos(math.tau * k / segments) + other * math.sin(math.tau * k / segments)) * radius)
                      for k in range(segments)])
    for i in range(n if closed else n - 1):
        low, high = rings[i], rings[(i + 1) % n]
        if closed and i == n - 1:
            # The frame may have turned on the way round: join to the nearest vertex.
            shift = min(range(segments), key=lambda s: (high[s].co - low[0].co).length)
            high = high[shift:] + high[:shift]
        for k in range(segments):
            bm.faces.new([low[k], low[(k + 1) % segments], high[(k + 1) % segments], high[k]]).smooth = True
    if not closed:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    return faced(bm)


def drop(*names):
    for name in names:
        bpy.data.objects.remove(bpy.data.objects[name])


# --- Turret --------------------------------------------------------------------------------------------------
FOOT = [(-1.45, 1.45), (1.45, 1.45), (1.45, -0.85), (0.85, -1.45), (-0.85, -1.45), (-1.45, -0.85)]
REAR, RIGHT, FRONT_R, FRONT, FRONT_L, LEFT = [(i, (i + 1) % 6) for i in range(6)]


def corner(i, y):
    t = (y - 2.0) / .92
    k = 1 - .08 * t
    return V(FOOT[i][0] * k, y, FOOT[i][1] * k + .02 * t)


def on_face(face, u, y, lift=0.0):
    """A point on a side of the turret: u along it (0..1), at height y, lifted off it."""
    i, j = face
    low, high = corner(i, y).lerp(corner(j, y), u), corner(i, y + .1).lerp(corner(j, y + .1), u)
    along = corner(j, y) - corner(i, y)
    n = along.cross(high - low).normalized()
    if n.dot(V(low.x, 0, low.z)) < 0:
        n = -n
    return low + n * lift, n


def face_plate(bm, face, u0, u1, y0, y1, thick, base=-.01):
    corners = []
    for lift in (base, thick):
        corners.append([bm.verts.new(b(*on_face(face, u, y, lift)[0])) for u, y in ((u0, y0), (u1, y0), (u1, y1), (u0, y1))])
    low, high = corners
    bm.faces.new(low)
    bm.faces.new(high[::-1])
    for i in range(4):
        bm.faces.new([low[i], low[(i + 1) % 4], high[(i + 1) % 4], high[i]])
    return faced(bm)


def face_bolts(bm, face, places, lift):
    for u, y in places:
        at, n = on_face(face, u, y, lift)
        bolt(bm, at, n)


def octagon(hx, y0, y1, c):
    return [(-hx + c, y0), (hx - c, y0), (hx, y0 + c), (hx, y1 - c), (hx - c, y1), (-hx + c, y1), (-hx, y1 - c), (-hx, y0 + c)]


def plate_on(bm, bolts, face, u0, u1, y0, y1, thick):
    """A plate fixed on a side, with a bolt in each corner."""
    u0, u1 = sorted((u0, u1))
    face_plate(bm, face, u0, u1, y0, y1, thick)
    du = .08 / (corner(face[1], y0) - corner(face[0], y0)).length
    for u in (u0 + du, u1 - du):
        for y in (y0 + .08, y1 - .08):
            at, n = on_face(face, u, y, thick)
            bolt(bolts, at, n, .032, .026)


def windowed_plate(bm, face, us, ys, thick, base=-.01, window=True):
    """A plate on a side as a 3 x 3 grid; with `window` the middle cell is cut out of it."""
    us = sorted(us)
    grid = [[[bm.verts.new(b(*on_face(face, u, y, lift)[0])) for y in ys] for u in us] for lift in (base, thick)]
    cells = {(i, j) for i in range(3) for j in range(3)} - ({(1, 1)} if window else set())
    for i, j in cells:
        ring = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))
        bm.faces.new([grid[0][a][c] for a, c in ring])
        bm.faces.new([grid[1][a][c] for a, c in ring][::-1])
        for (a, c), (d, e), beside in zip(ring, ring[1:] + ring[:1], ((i, j - 1), (i + 1, j), (i, j + 1), (i - 1, j))):
            if beside not in cells:
                bm.faces.new([grid[0][a][c], grid[0][d][e], grid[1][d][e], grid[1][a][c]])
    return faced(bm)


def smooth(points, steps=8):
    """A soft curve through the points (Catmull-Rom)."""
    p = [V(*q) for q in points]
    p = [p[0]] + p + [p[-1]]
    out = []
    for a, c, d, e in zip(p, p[1:], p[2:], p[3:]):
        for k in range(steps):
            s = k / steps
            out.append(.5 * (2 * c + (d - a) * s + (2 * a - 5 * c + 4 * d - e) * s * s + (3 * c - a - 3 * d + e) * s ** 3))
    return out + [p[-2]]


def turret(s):
    drop("turret.stripes", "turret.smoke_dischargers")
    m = "turret"
    plates, second, bolts, orange, skirt, boxes, fittings, smoke = (bmesh.new() for _ in range(8))
    # Two plates a side that follow the turret's own edges, one joint between them; the front one has a
    # recess for the smoke dischargers.
    y0, y1 = 2.22, 2.85
    for face, split, rearwards in ((RIGHT, .3, False), (LEFT, .52, True)):
        u = (lambda z: (z + .85) / 2.3) if rearwards else (lambda z: (1.45 - z) / 2.3)
        margin = .07 / 2.3
        front_edge, rear_edge = (margin, 1 - margin) if rearwards else (1 - margin, margin)
        windowed_plate(second, face, [front_edge, u(-.62), u(-.08), u(split - .02)], [y0, 2.46, 2.64, y1], .05)
        a, c = sorted((u(split + .02), rear_edge))
        face_plate(plates, face, a, c, y0, y1, .05)
        length = (corner(face[1], 2.5) - corner(face[0], 2.5)).length
        for a, c in (sorted((front_edge, u(split - .02))), sorted((u(split + .02), rear_edge))):
            for uu in (a + .09 / length, c - .09 / length):
                for y in (y0 + .09, y1 - .09):
                    at, n = on_face(face, uu, y, .05)
                    bolt(bolts, at, n, .032, .026)
        a, c = sorted((u(-.05), u(1.3)))
        face_plate(orange, face, a, c, 2.34, 2.42, .058, -.004)
    for side in (-1, 1):
        for z in (-.52, -.35, -.18):
            round_between(smoke, (side * 1.375, 2.55, z), (side * 1.585, 2.55, z), .055, 12)
    # Stowage on one side only.
    for z0, z1 in ((.8, 1.08), (1.12, 1.38)):
        box((-1.56, 2.2, z0), (-1.38, 2.62, z1), bm=boxes)
        box((-1.575, 2.5, z0 + .03), (-1.555, 2.56, z1 - .03), bm=fittings)
    for face in (FRONT_R, FRONT_L):
        face_plate(second, face, .085, .915, y0, y1, .05)
        face_bolts(bolts, face, [(uu, y) for uu in (.19, .81) for y in (y0 + .09, y1 - .09)], .05)
    for face in (REAR, RIGHT, FRONT_R, FRONT, FRONT_L, LEFT):
        face_plate(skirt, face, -.012, 1.012, 2.0, 2.15, .06)
    seat = [(-1.47, 2.04), (-1.40, 2.04), (-1.32, 2.74), (-1.47, 2.74)]
    s.part(m, "mantlet_seat", prism(seat, "x", -.56, .56), "steel", bevel=.02)
    s.part(m, "mantlet_neck", box((-.3, 2.12, -1.5), (.3, 2.6, -1.46)), "track")
    roof = bmesh.new()
    prism([(-.74, -1.27), (.74, -1.27), (1.28, -.74), (1.28, -.09), (-1.28, -.09), (-1.28, -.74)], "y", 2.915, 2.95, bm=roof)
    prism([(-1.28, -.04), (1.28, -.04), (1.28, 1.29), (-1.28, 1.29)], "y", 2.915, 2.95, bm=roof)
    s.part(m, "roof_plates", roof, "paint", bevel=.01)
    s.part(m, "second_hatch", cyl((-.52, 2.98, .68), "y", .22, .07), "steel", bevel=.015)
    for x in (-.62, -.42):
        box((x - .045, 2.95, .87), (x + .045, 3.04, .98), bm=fittings)
    pipe(fittings, [(-.62, 3.0, .56), (-.62, 3.08, .56), (-.42, 3.08, .56), (-.42, 3.0, .56)], .022)
    pipe(fittings, [(.52, 3.15, .55), (.52, 3.21, .55), (.72, 3.21, .55), (.72, 3.15, .55)], .018)
    for x in (-1.08, 1.08):
        for z in (-.62, 1.08):
            pipe(fittings, [(x, 2.93, z - .055), (x, 2.985, z - .03), (x, 2.985, z + .03), (x, 2.93, z + .055)], .015)
    pipe(fittings, [(-1.02, 2.93, -.97), (-1.02, 3.15, -.97), (-.58, 3.15, -.97), (-.58, 2.93, -.97)], .022)
    for x in (-1.25, 0.0, 1.25):
        for y in (2.45, 2.7):
            box((x - .03, y - .025, 1.33), (x + .03, y + .025, 1.5), bm=fittings)
    s.part(m, "skirt", skirt, "steel", bevel=.012)
    s.part(m, "cheek_plates", plates, "paint", bevel=.016)
    s.part(m, "cheek_plates_second", second, "panel", bevel=.016)
    s.part(m, "stowage", boxes, "panel", bevel=.025)
    s.part(m, "fittings", fittings, "steel", bevel=.006)
    s.part(m, "smoke_dischargers", smoke, "steel")
    s.part(m, "stripes", orange, "accent")
    s.part(m, "bolts", bolts, "paint")


# --- Cannon (also on the player's vehicle: stays in x ±0.5, z -4.5..-1.5) ---------------------------------------

def cannon(s):
    drop("heavy_cannon.mantlet")
    m = "heavy_cannon"
    steel, bolts = bmesh.new(), bmesh.new()
    s.part(m, "mantlet", prism(octagon(.47, 2.05, 2.72, .12), "z", -1.62, -1.5), "paint", bevel=.018)
    s.part(m, "mantlet_nose", prism(octagon(.43, 2.07, 2.66, .14), "z", -1.62, -2.04,
                                    top_points=octagon(.23, 2.09, 2.45, .08)), "paint", bevel=.02)
    round_between(steel, (0, 2.25, -2.0), (0, 2.25, -2.18), .165, 20)
    for side in (-1, 1):
        round_between(steel, (side * .32, 2.3, -1.76), (side * .47, 2.3, -1.76), .15, 16)
        for dy, dz in ((.08, .08), (.08, -.08), (-.08, .08), (-.08, -.08)):
            bolt(bolts, (side * .47, 2.3 + dy, -1.76 + dz), (side, 0, 0), .032, .022)
    s.part(m, "collar_and_caps", steel, "steel", bevel=.012)
    # Bottom at y 2.0: the vehicle's roof is there, and nothing of the tank rises above 1.97.
    cradle = [(-1.5, 2.0), (-1.86, 2.0), (-1.78, 2.07), (-1.5, 2.07)]
    s.part(m, "cradle", prism(cradle, "x", -.23, .23), "steel", bevel=.012)
    s.part(m, "bolts", bolts, "panel")


# --- Hull, glacis, engine deck ---------------------------------------------------------------------------------

def glacis(s):
    drop("glacis.headlights", "glacis.stripe")
    low, high = V(0, .72, -3.45), V(0, 1.5, -2.62)
    along = (high - low).normalized()
    out = V(0, -along.z, along.y)
    if out.z > 0:
        out = -out
    plates, lips, bolts, steel, lens = (bmesh.new() for _ in range(5))
    mid, half, wide = low.lerp(high, .5) + out * .026, .5, .92
    obox(plates, mid, (V(wide, 0, 0), along * half, out * .032))
    for dx in (-wide + .09, wide - .09):
        for dy in (-half + .09, half - .09):
            bolt(bolts, mid + V(dx, 0, 0) + along * dy + out * .032, out, .032, .026)
    stripe = bmesh.new()
    obox(stripe, low.lerp(high, .55) + out * .06, (V(.85, 0, 0), along * .07, out * .006))
    s.part("glacis", "stripe", faced(stripe), "accent")
    slope = (V(0, 1.5, -2.5) - V(0, 1.08, -2.98)).normalized()
    up = V(0, slope.z, -slope.y)
    for x in (-1.5, 1.5):
        mid = V(x, 1.29, -2.74) + up * .02
        obox(lips, mid, (V(.52, 0, 0), slope * .3, up * .028))
        box((x - .53, .99, -3.02), (x + .53, 1.09, -2.96), bm=lips)
        box((x - .06, 1.08, -2.9), (x + .06, 1.25, -2.8), bm=steel)
        round_between(steel, (x, 1.33, -2.96), (x, 1.33, -2.76), .12, 16)
        round_between(lens, (x, 1.33, -2.982), (x, 1.33, -2.955), .085, 16)
        # A guard that rises from the fender's front edge and goes round the lamp.
        arc = [(x - .165 * math.cos(math.pi * k / 16), 1.33 + .165 * math.sin(math.pi * k / 16), -3.01) for k in range(17)]
        tube(steel, [(x - .165, 1.07, -3.01)] + arc + [(x + .165, 1.07, -3.01)], .018)
        # It passes in front of the lens and round the housing without touching either.
        assert -3.01 + .018 < -2.982 and .165 - .018 > .12
    s.part("glacis", "applique", faced(plates), "panel", bevel=.016)
    s.part("glacis", "fender_lips", faced(lips), "panel", bevel=.012)
    s.part("glacis", "headlights", lens, "glass")
    s.part("glacis", "light_housings", steel, "steel", bevel=.008)
    s.part("glacis", "bolts", bolts, "panel")


def hull(s):
    drop("hull.stripes")
    stripes, lips, steel, sides, dark = (bmesh.new() for _ in range(5))
    for side in (-1, 1):
        a, c = sorted((side * 2.012, side * 2.018))
        box((a, 1.2, -2.4), (c, 1.27, 2.4), bm=stripes)
        a, c = sorted((side * 1.98, side * 2.07))
        box((a, 1.4, -2.49), (c, 1.53, 2.49), bm=lips)
        # The side in three sheets: two joints from edge to edge, away from the turret's.
        a, c = sorted((side * 1.99, side * 2.014))
        for z0, z1 in ((-2.47, -.92), (-.88, 1.33), (1.37, 2.47)):
            box((a, 1.02, z0), (c, 1.41, z1), bm=sides)
    # One tow cable with an eye at each end and two clamps, and a pair of tools: right side only.
    path = smooth([(1.3, 1.535, -1.62), (1.27, 1.535, -2.02), (1.48, 1.535, -2.3), (1.74, 1.535, -2.28),
                   (1.88, 1.535, -1.95), (1.87, 1.535, -1.4), (1.72, 1.535, -1.07), (1.47, 1.535, -1.02),
                   (1.33, 1.535, -1.24)])
    tube(dark, path, .027, 12)
    for end, inward in ((path[0], path[0] - path[2]), (path[-1], path[-1] - path[-3])):
        centre = end + inward.normalized() * .065
        tube(dark, [(centre.x + .065 * math.cos(math.tau * k / 24), centre.y, centre.z + .065 * math.sin(math.tau * k / 24))
                    for k in range(24)], .019, 10, closed=True)
    box((1.82, 1.5, -1.76), (1.94, 1.585, -1.66), bm=steel)
    box((1.56, 1.5, -2.37), (1.66, 1.585, -2.25), bm=steel)
    pipe(dark, [(1.5, 1.57, -.75), (1.5, 1.57, .35)], .033)
    box((1.37, 1.52, .22), (1.63, 1.57, .47), bm=steel)
    pipe(dark, [(1.8, 1.57, -.75), (1.8, 1.57, .47)], .028)
    for x in (1.5, 1.8):
        for z in (-.5, .15):
            box((x - .07, 1.52, z - .045), (x + .07, 1.61, z + .045), bm=steel)
    for x in (-.17, .17):
        box((x - .05, 1.53, -1.62), (x + .05, 1.6, -1.52), bm=steel)
    s.part("hull", "stripes", stripes, "accent")
    s.part("hull", "side_sheets", sides, "paint", bevel=.006)
    s.part("hull", "fender_lips", lips, "panel", bevel=.015)
    s.part("hull", "fittings", steel, "steel", bevel=.008)
    s.part("hull", "cable_and_tools", dark, "track")


def engine_deck(s):
    steel, plates, bolts = (bmesh.new() for _ in range(3))
    for x in (-1.36, 1.28):
        box((x, 1.9, 1.06), (x + .08, 1.97, 2.42), bm=steel)
    box((-1.36, 1.9, 1.02), (1.36, 1.97, 1.1), bm=steel)
    box((-1.36, 1.9, 2.38), (1.36, 1.97, 2.46), bm=steel)
    box((-.4, .82, 2.975), (.4, 1.44, 3.015), bm=plates)
    for x in (-.31, .31):
        for y in (.9, 1.36):
            bolt(bolts, (x, y, 3.015), (0, 0, 1), .032, .026)
        round_between(steel, (x - .08, 1.46, 3.0), (x + .08, 1.46, 3.0), .032)
    s.part("engine_deck", "grille_frame", steel, "steel", bevel=.008)
    s.part("engine_deck", "access_plate", plates, "panel", bevel=.012)
    s.part("engine_deck", "bolts", bolts, "panel")


def extended(original, extra):
    def build(s):
        original(s)
        extra(s)
    return build


for module, extra in (("turret", turret), ("heavy_cannon", cannon), ("glacis", glacis), ("hull", hull),
                      ("engine_deck", engine_deck)):
    T["BUILDERS"][module] = extended(T["BUILDERS"][module], extra)
T["MODELS"].mkdir(parents=True, exist_ok=True)
T["main"]()
# The same cubes as the game's tank: the layout made here has to be that one, and is not kept.
assert json.loads(MADE.read_text(encoding="utf-8")) == json.loads((HERE.parent / "tank_layout.json").read_text(encoding="utf-8"))
MADE.unlink()
