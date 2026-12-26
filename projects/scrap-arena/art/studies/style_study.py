"""Style study for Scrap Arena M2, made during the brainstorm of 2026-12-26: one
small four-wheeled vehicle made of modules, rendered with the three finishes
under the same light and camera, and once with modules of mixed finishes. The
owner chose the finish to show a module's level: L1 scrap, L2 clean
industrial, L3 painted in its maker's colours. A study, not game code; the
references it renders are in workspace/2026-12-25_scrap-arena/references/.

blender -b --factory-startup -P style_study.py -- <output folder> [variant ...]
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = Path(sys.argv[sys.argv.index("--") + 1])


def lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# --- Geometry -----------------------------------------------------------------

PARTS = []  # (object, module, slot)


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


AXIS = {"z": Matrix.Identity(4), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(math.pi / 2, 4, "X")}


def cyl(center, axis, radius, depth, seg=32, bm=None, radius2=None):
    bm = bm or bmesh.new()
    r = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=radius,
                              radius2=radius if radius2 is None else radius2, depth=depth)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ AXIS[axis], verts=r["verts"])
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.smooth = len(f.verts) == 4
    return bm


def part(module, slot, bm, bevel=0.0):
    mesh = bpy.data.meshes.new(f"{module}_{slot}")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.harden_normals = False
    mesh.materials.append(None)
    PARTS.append((obj, module, slot))
    return obj


def bolts(points, axis, module, r=0.035, h=0.03):
    bm = bmesh.new()
    for p in points:
        cyl(Vector(p), axis, r, h, seg=6, bm=bm)
    part(module, "steel", bm)


def build():
    # Chassis, the core module.
    part("chassis", "paint", box((-1.25, -0.72, 0.5), (1.15, 0.72, 1.15)), 0.05)
    side = bmesh.new()
    for s in (-1, 1):
        y0, y1 = sorted((s * 0.71, s * 0.745))
        box((-1.0, y0, 0.64), (-0.15, y1, 1.04), side)
        box((0.05, y0, 0.64), (0.6, y1, 1.04), side)
    part("chassis", "panel", side, 0.01)
    grille = bmesh.new()
    for i in range(7):
        x = -1.15 + i * 0.09
        box((x, -0.45, 1.15), (x + 0.05, 0.45, 1.19), grille)
    part("chassis", "steel", grille)
    stripe = bmesh.new()
    for s in (-1, 1):
        y = s * 0.735
        box((-1.2, y - 0.012, 0.56), (1.1, y + 0.012, 0.6), stripe)
    part("chassis", "accent", stripe)
    part("chassis", "steel", cyl(Vector((0.55, 0.3, 1.17)), "z", 0.17, 0.05), 0.01)
    exhaust = bmesh.new()
    cyl(Vector((-1.32, 0.5, 1.05)), "z", 0.06, 0.55, seg=16, bm=exhaust)
    part("chassis", "steel", exhaust)

    # Sensor head.
    part("sensor", "paint", box((-1.05, -0.32, 1.15), (-0.45, 0.32, 1.48)), 0.04)
    part("sensor", "glass", box((-0.47, -0.25, 1.28), (-0.43, 0.25, 1.38)))
    part("sensor", "steel", cyl(Vector((-0.9, 0.2, 1.68)), "z", 0.012, 0.42, seg=8))

    # Front armour with a ram bar.
    rot = Matrix.Rotation(math.radians(-28), 4, "Y")
    part("armor", "paint", obox(Vector((1.32, 0, 0.86)), (0.12, 1.5, 0.78), rot), 0.025)
    centre = Vector((1.32, 0, 0.86))
    normal = rot @ Vector((1, 0, 0))
    up = rot @ Vector((0, 0, 1))
    stripes = bmesh.new()
    for i in range(4):
        y = -0.45 + i * 0.3
        obox(centre + normal * 0.065 + Vector((0, y, 0)), (0.02, 0.11, 0.55),
             rot @ Matrix.Rotation(math.radians(30), 4, "X"), stripes)
    part("armor", "accent", stripes)
    bm = bmesh.new()
    for y in (-0.66, 0.66):
        for dz in (-0.28, 0.28):
            q = centre + normal * 0.07 + up * dz + Vector((0, y, 0))
            r = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.04, radius2=0.04, depth=0.04)
            bmesh.ops.transform(bm, matrix=Matrix.Translation(q) @ rot @ AXIS["x"], verts=r["verts"])
    part("armor", "steel", bm)
    ram = bmesh.new()
    box((1.45, -0.8, 0.5), (1.62, 0.8, 0.62), ram)
    for y in (-0.5, 0.5):
        box((1.15, y - 0.06, 0.5), (1.5, y + 0.06, 0.6), ram)
    part("armor", "steel", ram, 0.02)

    # Cannon on a turret ring.
    part("cannon", "steel", cyl(Vector((0.1, 0, 1.18)), "z", 0.42, 0.07, seg=40), 0.01)
    bolts([(0.1 + 0.36 * math.cos(a), 0.36 * math.sin(a), 1.22) for a in [i * math.pi / 4 for i in range(8)]],
          "z", "cannon", r=0.03, h=0.03)
    part("cannon", "paint", box((-0.22, -0.3, 1.22), (0.42, 0.3, 1.58)), 0.05)
    part("cannon", "panel", box((0.42, -0.18, 1.28), (0.58, 0.18, 1.52)), 0.03)
    part("cannon", "steel", cyl(Vector((1.25, 0, 1.4)), "x", 0.075, 1.4, seg=20), 0.0)
    part("cannon", "steel", box((1.92, -0.11, 1.32), (2.1, 0.11, 1.48)), 0.015)
    part("cannon", "accent", box((-0.1, -0.31, 1.45), (0.3, 0.31, 1.5)))

    # Four wheels, each on an arm bolted to the chassis.
    for wx in (-0.75, 0.7):
        for s in (-1, 1):
            module = f"wheel_{'f' if wx > 0 else 'r'}{'l' if s > 0 else 'r'}"
            c = Vector((wx, s * 0.98, 0.5))
            part(module, "rubber", cyl(c, "y", 0.5, 0.36, seg=40), 0.02)
            tread = bmesh.new()
            for i in range(18):
                a = i * 2 * math.pi / 18
                rotm = Matrix.Rotation(a, 4, "Y")
                p = c + (rotm @ Vector((0.5, 0, 0)))
                obox(p, (0.07, 0.38, 0.12), rotm, tread)
            part(module, "rubber", tread, 0.01)
            part(module, "paint", cyl(c + Vector((0, s * 0.1, 0)), "y", 0.3, 0.2, seg=32), 0.015)
            part(module, "steel", cyl(c + Vector((0, s * 0.2, 0)), "y", 0.1, 0.06, seg=6), 0.005)
            arm = bmesh.new()
            y0, y1 = sorted((s * 0.7, s * 0.84))
            box((wx - 0.12, y0, 0.44), (wx + 0.12, y1, 0.6), arm)
            part(module, "steel", arm, 0.015)
            y0, y1 = sorted((s * 0.7, s * 1.22))
            part(module, "paint", box((wx - 0.56, y0, 1.04), (wx + 0.56, y1, 1.1)), 0.02)
            y0, y1 = sorted((s * 1.16, s * 1.22))
            part(module, "paint", box((wx - 0.56, y0, 0.9), (wx + 0.56, y1, 1.1)), 0.015)
            bolts([(wx + dx, s * 1.235, 1.0) for dx in (-0.4, 0.0, 0.4)], "y", module, r=0.025, h=0.02)


# --- Materials ----------------------------------------------------------------

def socket(sockets, identifier):
    return next(s for s in sockets if s.identifier == identifier)


def clean(name, color, metallic=0.05, roughness=0.5):
    m = bpy.data.materials.new(name)
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*lin(color), 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = roughness
    return m


def worn(name, color, seed, rust=0.5, metallic_base=0.05):
    """Faded paint with rust patches, chipped edges showing steel, and grime low down."""
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    n, l = nt.nodes, nt.links
    p = n["Principled BSDF"]
    tc = n.new("ShaderNodeTexCoord")
    mp = n.new("ShaderNodeMapping")
    mp.inputs["Location"].default_value = (seed * 3.1, seed * 1.7, seed * 0.9)
    l.new(tc.outputs["Object"], mp.inputs["Vector"])

    def noise(scale, detail, rough=0.6):
        t = n.new("ShaderNodeTexNoise")
        t.inputs["Scale"].default_value = scale
        t.inputs["Detail"].default_value = detail
        t.inputs["Roughness"].default_value = rough
        l.new(mp.outputs["Vector"], t.inputs["Vector"])
        return t

    def ramp(src, a, b, c0=(0, 0, 0, 1), c1=(1, 1, 1, 1)):
        r = n.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = a
        r.color_ramp.elements[0].color = c0
        r.color_ramp.elements[1].position = b
        r.color_ramp.elements[1].color = c1
        l.new(src, r.inputs["Fac"])
        return r

    def mix(fac, a, b, blend="MIX"):
        x = n.new("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = blend
        if isinstance(fac, float):
            socket(x.inputs, "Factor_Float").default_value = fac
        else:
            l.new(fac, socket(x.inputs, "Factor_Float"))
        for ident, v in (("A_Color", a), ("B_Color", b)):
            if isinstance(v, tuple):
                socket(x.inputs, ident).default_value = v
            else:
                l.new(v, socket(x.inputs, ident))
        return socket(x.outputs, "Result_Color")

    rust_mask = ramp(noise(2.6, 12).outputs["Fac"], 0.62 - rust * 0.2, 0.66 - rust * 0.2)
    chip_mask = ramp(noise(18, 6, 0.7).outputs["Fac"], 0.66, 0.69)
    rust_col = ramp(noise(14, 8).outputs["Fac"], 0.35, 0.7, (*lin((0.20, 0.08, 0.03)), 1), (*lin((0.52, 0.24, 0.08)), 1))
    paint_var = ramp(noise(5, 4).outputs["Fac"], 0.3, 0.75, (*lin(tuple(c * 0.82 for c in color)), 1),
                     (*lin(tuple(min(1, c * 1.08 + 0.04) for c in color)), 1))
    steel = (*lin((0.48, 0.48, 0.47)), 1)
    col = mix(chip_mask.outputs["Color"], paint_var.outputs["Color"], steel)
    col = mix(rust_mask.outputs["Color"], col, rust_col.outputs["Color"])
    # Grime towards the ground.
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], sep.inputs["Vector"])
    mr = n.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 0.35
    mr.inputs["From Max"].default_value = 1.1
    mr.inputs["To Min"].default_value = 0.55
    mr.inputs["To Max"].default_value = 1.0
    l.new(sep.outputs["Z"], mr.inputs["Value"])
    grime = n.new("ShaderNodeCombineColor")
    for ch in ("Red", "Green", "Blue"):
        l.new(mr.outputs["Result"], grime.inputs[ch])
    col = mix(1.0, col, grime.outputs["Color"], "MULTIPLY")
    l.new(col, p.inputs["Base Color"])
    # Metal where chipped, rough where rusty.
    met = n.new("ShaderNodeMath")
    met.operation = "MULTIPLY_ADD"
    l.new(chip_mask.outputs["Color"], met.inputs[0])
    met.inputs[1].default_value = 0.85
    met.inputs[2].default_value = metallic_base
    l.new(met.outputs[0], p.inputs["Metallic"])
    rough = n.new("ShaderNodeMapRange")
    rough.inputs["To Min"].default_value = 0.55
    rough.inputs["To Max"].default_value = 0.95
    l.new(rust_mask.outputs["Color"], rough.inputs["Value"])
    l.new(rough.outputs["Result"], p.inputs["Roughness"])
    bump = n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.25
    l.new(rust_mask.outputs["Color"], bump.inputs["Height"])
    l.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


GREY = (0.70, 0.71, 0.66)
PANEL = (0.46, 0.48, 0.46)
ORANGE = (0.93, 0.55, 0.12)


def palette_clean(paint, panel, accent):
    return {"paint": clean("paint", paint), "panel": clean("panel", panel), "accent": clean("accent", accent),
            "steel": clean("steel", (0.30, 0.31, 0.33), 0.7, 0.4), "rubber": clean("rubber", (0.09, 0.09, 0.09), 0, 0.9),
            "glass": clean("glass", (0.10, 0.22, 0.27), 0.3, 0.15)}


def module_source(module):
    return "wheel" if module.startswith("wheel") else module


def variants():
    common_rubber = clean("rubber", (0.09, 0.09, 0.09), 0, 0.9)
    a = palette_clean(GREY, PANEL, ORANGE)
    yield "l2-clean", lambda module, slot: a[slot]

    # Painted: each module keeps the paint of whoever built it.
    player = palette_clean(GREY, PANEL, ORANGE)
    gunner = palette_clean((0.30, 0.44, 0.74), (0.20, 0.28, 0.46), (0.92, 0.93, 0.95))
    warlord = palette_clean((0.50, 0.11, 0.09), (0.10, 0.10, 0.11), (0.95, 0.74, 0.10))
    tank = palette_clean((0.72, 0.62, 0.42), (0.50, 0.44, 0.32), (0.25, 0.25, 0.22))
    source = {"chassis": player, "sensor": player, "cannon": gunner, "armor": warlord, "wheel": tank}
    yield "l3-painted", lambda module, slot: source[module_source(module)][slot]

    # Scrap: faded mismatched paint, rust, chipped edges and grime.
    paints = {"chassis": (0.36, 0.42, 0.32), "sensor": (0.55, 0.53, 0.47), "cannon": (0.66, 0.52, 0.17),
              "armor": (0.42, 0.40, 0.38), "wheel": (0.58, 0.20, 0.14)}
    cache = {}

    def scrap(module, slot):
        src = module_source(module)
        key = (src, slot)
        if key in cache:
            return cache[key]
        seed = list(paints).index(src) + 1
        if slot in ("paint", "panel"):
            c = paints[src] if slot == "paint" else tuple(x * 0.7 for x in paints[src])
            m = worn(f"worn_{src}_{slot}", c, seed, rust=0.9 if src == "armor" else 0.5)
        elif slot == "steel":
            m = worn(f"worn_{src}_steel", (0.33, 0.32, 0.31), seed + 7, rust=0.8, metallic_base=0.6)
        elif slot == "accent":
            m = worn(f"worn_{src}_accent", (0.85, 0.62, 0.12), seed + 3, rust=0.4)
        elif slot == "rubber":
            m = common_rubber
        else:
            m = clean("glass_dirty", (0.12, 0.16, 0.15), 0.2, 0.45)
        cache[key] = m
        return m
    yield "l1-scrap", scrap

    # Mixed: one vehicle carrying modules of three qualities.
    def mixed(module, slot):
        src = module_source(module)
        if src in ("wheel", "armor"):
            return scrap(module, slot)
        if src == "cannon":
            return gunner[slot]
        return player[slot]
    yield "mixed", mixed


# --- Scene --------------------------------------------------------------------

def scene_setup():
    scene = bpy.context.scene
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.image_settings.file_format = "PNG"
    try:
        scene.eevee.taa_render_samples = 96
        scene.eevee.use_raytracing = True
    except AttributeError:
        pass
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("world")
    scene.world = world
    try:
        world.use_nodes = True
    except AttributeError:
        pass
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*lin((0.60, 0.66, 0.75)), 1)
    bg.inputs["Strength"].default_value = 0.9

    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy = 4.0
    sun_data.angle = math.radians(3)
    sun = bpy.data.objects.new("sun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = Vector((0.6, -1.0, 1.3)).to_track_quat("Z", "Y").to_euler()

    ground = bpy.data.meshes.new("ground")
    gbm = box((-30, -30, -0.1), (30, 30, 0.0))
    gbm.to_mesh(ground)
    gbm.free()
    gobj = bpy.data.objects.new("ground", ground)
    scene.collection.objects.link(gobj)
    gm = bpy.data.materials.new("concrete")
    nt = gm.node_tree
    tex = nt.nodes.new("ShaderNodeTexNoise")
    tex.inputs["Scale"].default_value = 1.5
    tex.inputs["Detail"].default_value = 8
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color = (*lin((0.36, 0.36, 0.35)), 1)
    r.color_ramp.elements[1].color = (*lin((0.47, 0.47, 0.45)), 1)
    nt.links.new(tex.outputs["Fac"], r.inputs["Fac"])
    p = nt.nodes["Principled BSDF"]
    nt.links.new(r.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.92
    ground.materials.append(gm)

    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 50
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((5.6, -4.9, 2.7))
    cam.rotation_euler = (Vector((0.15, 0.0, 0.85)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    return scene


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = scene_setup()
    build()
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index('--') + 2:] or None
    for name, pick in variants():
        if only and name not in only:
            continue
        for obj, module, slot in PARTS:
            obj.data.materials[0] = pick(module, slot)
        scene.render.filepath = str(OUT / f"m2-style-{name}.png")
        bpy.ops.render.render(write_still=True)
        print("rendered", name)


main()
