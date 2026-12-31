"""Render a Scrap Arena base in the M2 cel-wasteland look, for review.

  render_views(blend, out_dir, prefix, overlay=False, pose=None, views=VIEWS) -> [paths]

or from the command line:

  blender -b --factory-startup -P art/shared/cel_preview.py -- <blend> <out_dir> <prefix> [--overlay]

It opens a .blend that art/shared/base_pipeline.py saved (this replaces the
scene Blender holds), draws every placement of every type, the copies too,
and renders <out_dir>/<prefix>-front.png, -side.png, -top.png and
-three_quarter.png at 1600x900 with Eevee. With overlay, a fifth view,
<prefix>-overlay.png, shows the ports (orange), the skin anchors (cyan, at the
surface they seat on), the keep-clear volumes (red wire) and the occupancy
hulls (green wire), at every placement of their type. A pose moves
types' parts before anything is drawn, as their joints would turn them (a
legged base's legs at the ends of their ranges); views picks which of the four
views to render.

The look is the cel-wasteland variant of art/studies/cel_study.py, the one the
owner chose (workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png):
a toon material in three hard bands with warm light and purple shadows,
hard-edged rust, chips and grime drawn by the shader, dark outlines from an
inverted shell, a warm sky and dust haze. Each material slot of the vehicle
gets a wasteland colour here; the game's own shader draws the slots in play.
A .blend without the pipeline's build data (the vehicle's, the tank's) renders
too, as it was modelled, without copies or overlay.

  render_preview(design, folder, prefix, copied, target, eyes) -> [paths]

is the base scripts' quick look while modelling (their --preview option): it
renders the uncut model a base script holds in the scene before
BaseBuild.finish, plainly, with Eevee, drawing the copies of the one type a
wheeled base places more than once; a base with no such type passes None.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from base_pipeline import (FORWARD, convex_hull, copy_matrix, place_hull, place_point, read_build,  # noqa: E402
                           run_main, split_placements)
from modelling import b, bm_box, bm_tube, linear, make_material  # noqa: E402

WIDTH, HEIGHT = 1600, 900
SAMPLES = 8
VIEWS = ("front", "side", "top", "three_quarter")
# The cel-wasteland style of art/studies/cel_study.py.
STYLE = dict(bands=[(0.0, 0.0), (0.2, 0.45), (0.5, 1.0)], shadow=(0.38, 0.26, 0.42), ink=(0.11, 0.06, 0.04),
             ink_width=0.022, wear=1.4, rim=0.25, fog_depth=58.0, fog_amount=0.6, spec=0.4,
             sky=((0.98, 0.72, 0.42), (0.85, 0.52, 0.35)), sun=(1.0, 0.86, 0.62), ambient=0.18,
             fog_colour=(0.93, 0.70, 0.48))
# Wasteland colours of the vehicle's material slots, from the study's palette.
PALETTE = {
    "paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
    "track": (0.20, 0.21, 0.22), "rubber": (0.07, 0.07, 0.07), "accent": (0.95, 0.72, 0.08),
    "glass": (0.12, 0.20, 0.24), "marking": (0.90, 0.88, 0.80), "lamp": (1.0, 0.85, 0.55),
    "cut": (0.16, 0.13, 0.11), "ground": (0.30, 0.29, 0.27),
}
# How rusty and chipped each slot is drawn: (rust coverage, chips).
WEAR = {"paint": (0.45, 0.5), "panel": (0.35, 0.6), "steel": (0.25, 0.2), "track": (0.15, 0.3),
        "accent": (0.2, 0.5), "marking": (0.2, 0.4)}
METAL = {"steel": 0.5, "glass": 0.8, "lamp": 0.0, "rubber": 0.0}
LIT = {"lamp"}
OVERLAY = {"port": (1.0, 0.42, 0.02), "anchor": (0.05, 0.85, 1.0), "keep_clear": (1.0, 0.06, 0.04),
           "occupancy": (0.1, 0.9, 0.2)}


# --- Materials, from art/studies/cel_study.py ----------------------------------------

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

    def link(self, a, b_):
        self.l.new(a, b_)

    def mix(self, fac, a, b_, blend="MIX"):
        x = self.n.new("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = blend
        x.clamp_result = False
        for ident, v in (("Factor_Float", fac), ("A_Color", a), ("B_Color", b_)):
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

    def clear(self, keep):
        for node in list(self.n):
            if node.type != keep:
                self.n.remove(node)
        return next(node for node in self.n if node.type == keep)


def base_colour(g, slot, seed):
    """The slot's colour with hard-edged rust patches, chipped paint and grime."""
    col = (*linear(PALETTE[slot]), 1.0)
    rust_amt, chips = WEAR.get(slot, (0.0, 0.0))
    wear = STYLE["wear"]
    tc = g.new("ShaderNodeTexCoord")
    mp = g.new("ShaderNodeMapping")
    mp.inputs["Location"].default_value = (seed * 3.1, seed * 1.7, seed * 0.9)
    g.link(tc.outputs["Object"], mp.inputs["Vector"])
    vec = mp.outputs["Vector"]
    out = col
    if slot == "ground":
        dirt = g.ramp(g.noise(vec, 0.35, 6), [(0.5, 0.0), (0.5, 1.0)])
        out = g.mix(dirt, out, tuple(min(1.0, c * 1.22 + 0.01) for c in col[:3]))
        cracks = g.ramp(g.noise(vec, 2.2, 8, 0.5), [(0.0, 1.0), (0.47, 1.0), (0.475, 0.0), (0.485, 0.0), (0.49, 1.0)])
        return g.mix(cracks, (*[c * 0.5 for c in col[:3]], 1.0), out)
    if rust_amt > 0:
        t = 0.66 - min(rust_amt * wear, 1.2) * 0.2
        mask = g.ramp(g.noise(vec, 2.4, 8), [(t, 0.0), (t, 1.0)])
        rust = g.mix(g.ramp(g.noise(vec, 9, 4), [(0.5, 0.0), (0.5, 1.0)]), (*linear((0.32, 0.13, 0.05)), 1.0),
                     (*linear((0.62, 0.32, 0.12)), 1.0))
        out = g.mix(mask, out, rust)
    if chips > 0:
        t = 0.72 - min(chips * wear, 1.0) * 0.06
        mask = g.ramp(g.noise(vec, 16, 5, 0.7), [(t, 0.0), (t, 1.0)])
        out = g.mix(mask, out, (*linear((0.62, 0.62, 0.6)), 1.0))
    if slot in ("cut", "lamp"):
        return out
    # Dirt kicked up low down.
    geo = g.new("ShaderNodeNewGeometry")
    sep = g.new("ShaderNodeSeparateXYZ")
    g.link(geo.outputs["Position"], sep.inputs["Vector"])
    edge = g.new("ShaderNodeMath")
    edge.operation = "ADD"
    g.link(sep.outputs["Z"], edge.inputs[0])
    g.link(g.noise(vec, 3, 2), edge.inputs[1])
    low = g.ramp(edge.outputs[0], [(0.0, 1.0), (0.95, 1.0), (0.95, 0.0)])
    amount = g.new("ShaderNodeMath")
    amount.operation = "MULTIPLY"
    g.link(low, amount.inputs[0])
    # A style may ask for a clean machine: STYLE["dirt"] = 0.
    amount.inputs[1].default_value = STYLE.get("dirt", 0.55)
    return g.mix(amount.outputs[0], out, (*linear((0.42, 0.34, 0.24)), 1.0))


def toon(slot, seed, fog_near):
    m = bpy.data.materials.new(f"toon_{slot}_{seed}")
    g = Graph(m)
    out = g.clear("OUTPUT_MATERIAL")
    base = base_colour(g, slot, seed)
    if slot in LIT:
        em = g.new("ShaderNodeEmission")
        # A slot without wear has a plain colour, not a node's output.
        if isinstance(base, tuple):
            em.inputs["Color"].default_value = base
        else:
            g.link(base, em.inputs["Color"])
        g.link(em.outputs[0], out.inputs["Surface"])
        return m
    diff = g.new("ShaderNodeBsdfDiffuse")
    diff.inputs["Color"].default_value = (1, 1, 1, 1)
    s2r = g.new("ShaderNodeShaderToRGB")
    g.link(diff.outputs[0], s2r.inputs[0])
    bw = g.new("ShaderNodeRGBToBW")
    g.link(s2r.outputs["Color"], bw.inputs[0])
    lit = g.ramp(bw.outputs[0], STYLE["bands"])
    shadow = g.mix(1.0, base, (*STYLE["shadow"], 1.0), "MULTIPLY")
    col = g.mix(lit, shadow, g.mix(1.0, base, (*STYLE["sun"], 1.0), "MULTIPLY"))
    metal = METAL.get(slot, 0.15)
    if metal > 0.0:
        gl = g.new("ShaderNodeBsdfGlossy")
        gl.inputs["Roughness"].default_value = 0.22
        s2 = g.new("ShaderNodeShaderToRGB")
        g.link(gl.outputs[0], s2.inputs[0])
        bw2 = g.new("ShaderNodeRGBToBW")
        g.link(s2.outputs["Color"], bw2.inputs[0])
        hi = g.ramp(bw2.outputs[0], [(0.0, 0.0), (0.55, STYLE["spec"] * metal)])
        col = g.mix(hi, col, (1.0, 0.98, 0.92, 1.0))
    lw = g.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    rim = g.ramp(lw.outputs["Facing"], [(0.0, 0.0), (0.72, STYLE["rim"])])
    col = g.mix(g.mix(1.0, rim, lit, "MULTIPLY"), col, (*STYLE["sky"][0], 1.0))
    cam = g.new("ShaderNodeCameraData")
    mr = g.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = fog_near
    mr.inputs["From Max"].default_value = fog_near + STYLE["fog_depth"]
    mr.inputs["To Max"].default_value = STYLE["fog_amount"]
    g.link(cam.outputs["View Distance"], mr.inputs["Value"])
    col = g.mix(mr.outputs["Result"], col, (*linear(STYLE["fog_colour"]), 1.0))
    em = g.new("ShaderNodeEmission")
    g.link(col, em.inputs["Color"])
    g.link(em.outputs[0], out.inputs["Surface"])
    return m


def flat(name, colour, backface=False):
    """An emission material of one colour: the ink, the overlay."""
    m = bpy.data.materials.new(name)
    g = Graph(m)
    out = g.clear("OUTPUT_MATERIAL")
    em = g.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*colour, 1.0)
    g.link(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = backface
    return m


def world():
    w = bpy.data.worlds.new("wasteland")
    g = Graph(w)
    out = g.clear("OUTPUT_WORLD")
    tc = g.new("ShaderNodeTexCoord")
    sep = g.new("ShaderNodeSeparateXYZ")
    g.link(tc.outputs["Generated"], sep.inputs["Vector"])
    sky = STYLE["sky"]
    grad = g.ramp(sep.outputs["Z"], [(0.0, (*linear(sky[0]), 1.0)), (0.45, (*linear(sky[1]), 1.0))], "LINEAR")
    bg_sky = g.new("ShaderNodeBackground")
    g.link(grad, bg_sky.inputs["Color"])
    bg_amb = g.new("ShaderNodeBackground")
    bg_amb.inputs["Color"].default_value = (1, 1, 1, 1)
    bg_amb.inputs["Strength"].default_value = STYLE["ambient"]
    lp = g.new("ShaderNodeLightPath")
    mx = g.new("ShaderNodeMixShader")
    g.link(lp.outputs["Is Camera Ray"], mx.inputs[0])
    g.link(bg_amb.outputs[0], mx.inputs[1])
    g.link(bg_sky.outputs[0], mx.inputs[2])
    g.link(mx.outputs[0], out.inputs["Surface"])
    return w


# --- The scene ----------------------------------------------------------------------

def slot_of(obj):
    slot = obj.get("slot")
    if slot is None and obj.data.materials and obj.data.materials[0]:
        slot = obj.data.materials[0].name.split(".")[0]
    return slot if slot in PALETTE else "panel"


def base_objects(scene, build):
    """The base's mesh objects that render, with copies added for every
    placement past the first."""
    objects = [obj for obj in scene.objects if obj.type == "MESH" and not obj.hide_render]
    if build is None:
        return objects
    layout = build["layout"]
    for type_id, entry in layout["types"].items():
        collection = bpy.data.collections.get(type_id)
        if collection is None:
            continue
        _modelled, copies = split_placements(type_id, tuple(entry["origin"]), layout["design"])
        for placement in copies:
            matrix = copy_matrix(entry["origin"], placement)
            for obj in [o for o in collection.objects if o.type == "MESH" and not o.hide_render]:
                twin = obj.copy()
                twin.matrix_world = matrix @ obj.matrix_world
                scene.collection.objects.link(twin)
                objects.append(twin)
    return objects


def dress(objects, fog_near):
    """Gives each part its slot's toon material, its wear patterns offset by a
    seed from its name, and an ink outline."""
    ink = flat("ink", linear(STYLE["ink"]), backface=True)
    cache = {}
    # A copy shares its mesh with the part it copies, so each mesh is dressed once.
    for mesh, obj in {obj.data: obj for obj in reversed(objects)}.items():
        key = (slot_of(obj), sum(ord(c) for c in obj.name) % 97)
        if key not in cache:
            cache[key] = toon(*key, fog_near)
        mesh.materials.clear()
        mesh.materials.append(cache[key])
        mesh.materials.append(ink)
    for obj in objects:
        mod = obj.modifiers.new("ink", "SOLIDIFY")
        mod.thickness = 0.006 if min(obj.dimensions) < 0.2 else STYLE["ink_width"]
        mod.offset = 1.0
        mod.use_flip_normals = True
        mod.use_rim = False
        mod.material_offset = 1


def bounds(objects):
    corners = [obj.matrix_world @ Vector(c) for obj in objects for c in obj.bound_box]
    return Vector(min(c[i] for c in corners) for i in range(3)), Vector(max(c[i] for c in corners) for i in range(3))


def add_object(scene, name, bm, material=None):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if material is not None:
        mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    return obj


def setting(scene):
    """The sun, the sky and a ground of cracked concrete."""
    scene.world = world()
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.angle = math.radians(0.6)
    sun_data.energy = 0.85
    sun = bpy.data.objects.new("sun", sun_data)
    scene.collection.objects.link(sun)
    # From the front left and above, in Blender space (Godot -z is Blender +y).
    sun.rotation_euler = Vector((-0.55, 0.9, 1.25)).to_track_quat("Z", "Y").to_euler()
    return add_object(scene, "ground", bm_box((-60.0, -0.1, -60.0), (60.0, -0.001, 60.0)))


def camera(scene):
    data = bpy.data.cameras.new("camera")
    data.clip_end = 400.0
    cam = bpy.data.objects.new("camera", data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def frame(cam, view, lo, hi):
    """Points the camera at the base's box: three straight views in
    orthographic projection, the three-quarter one in perspective."""
    centre = (lo + hi) / 2
    size = hi - lo
    aspect = WIDTH / HEIGHT
    if view == "three_quarter":
        cam.data.type = "PERSP"
        cam.data.lens = 50.0
        radius = size.length / 2
        half_height = math.atan(cam.data.sensor_width / 2 / cam.data.lens / aspect)
        distance = radius / math.sin(half_height) * 1.05
        direction = Vector((-1.0, 1.15, 0.75)).normalized()
        cam.location = centre + direction * distance
        cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
        return distance
    cam.data.type = "ORTHO"
    if view == "front":
        across, up, direction = size.x, size.z, Vector((0.0, 1.0, 0.0))
    elif view == "side":
        across, up, direction = size.y, size.z, Vector((-1.0, 0.0, 0.0))
    else:
        across, up, direction = size.x, size.y, Vector((0.0, 0.0, 1.0))
    cam.data.ortho_scale = max(across, up * aspect) * 1.2
    cam.location = centre + direction * (size.length + 4.0)
    if view == "top":
        cam.rotation_euler = (0.0, 0.0, 0.0)
    else:
        cam.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    return size.length + 4.0


def overlay_objects(scene, build):
    """Ports, anchors, keep-clear volumes and occupancy hulls as coloured
    shapes, at every placement of their type."""
    port_m = flat("overlay_port", OVERLAY["port"])
    anchor_m = flat("overlay_anchor", OVERLAY["anchor"])
    clear_m = flat("overlay_keep_clear", OVERLAY["keep_clear"])
    occupancy_m = flat("overlay_occupancy", OVERLAY["occupancy"])
    ports, anchors, volumes, hulls = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    layout = build["layout"]
    for type_id, entry in layout["types"].items():
        for placement in (p for p in layout["design"] if p["type"] == type_id):
            def at(point):
                return place_point(placement, point)

            def towards(direction):
                d = Vector(direction)
                return (at(d) - at(Vector())).normalized()

            for port in entry["ports"]:
                p, n, u = at(port["p"]), towards(port["n"]), towards(port["u"])
                bm_tube(ports, tuple(p), tuple(p + n * 0.3), 0.025, segments=8)
                bm_tube(ports, tuple(p + n * 0.3), tuple(p + n * 0.42), 0.06, segments=8, radius_end=0.0)
                bm_tube(ports, tuple(p + n * 0.04), tuple(p + n * 0.04 + u * 0.16), 0.018, segments=6)
            for anchor in entry["anchors"]:
                total = sum((Vector(f) for f in anchor["faces"]), Vector())
                seat = Vector(anchor["p"]) + total * (anchor["offset"] or 0.0)
                p, n = at(seat), towards(anchor["n"])
                size = 0.03 if anchor["kind"] != "hanger" else 0.05
                bm_box(tuple(p - Vector((size,) * 3)), tuple(p + Vector((size,) * 3)), bm=anchors)
                bm_tube(anchors, tuple(p), tuple(p + n * 0.1), 0.008, segments=6)
            for volume in entry["keep_clear"]:
                centre = at(volume["center"])
                if volume["shape"] == "box":
                    half = Vector(volume["size"]) / 2
                    corners = [at(Vector(volume["center"]) + Vector((sx * half.x, sy * half.y, sz * half.z)))
                               for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
                    lo = Vector(min(c[i] for c in corners) for i in range(3))
                    hi = Vector(max(c[i] for c in corners) for i in range(3))
                    bm_box(tuple(lo), tuple(hi), bm=volumes)
                else:
                    axis = towards(volume["axis"])
                    half = axis * volume["half_length"]
                    bm_tube(volumes, tuple(centre - half), tuple(centre + half), volume["radius"], segments=24)
            for shape in entry.get("occupancy") or []:
                convex_hull([b(*p) for p in place_hull(placement, shape["points"])], bm=hulls, merge_flat=True)
    shapes = [add_object(scene, "overlay_ports", ports, port_m),
              add_object(scene, "overlay_anchors", anchors, anchor_m)]
    wires = [add_object(scene, "overlay_keep_clear", volumes, clear_m),
             add_object(scene, "overlay_occupancy", hulls, occupancy_m)]
    for wire, thickness in zip(wires, (0.015, 0.01)):
        mod = wire.modifiers.new("wire", "WIREFRAME")
        mod.thickness = thickness
    return shapes + wires


def render(scene, path):
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print(f"rendered {path}")
    return path


def render_views(blend, out_dir, prefix, overlay=False, pose=None, views=VIEWS):
    """Renders a base's .blend from the front, the side, the top and three
    quarters (or only the given views), and with overlay a fifth view of its
    attachments. pose, {type: Blender-space 4x4 matrix}, first moves each part
    of a type by its matrix, at every placement. Returns the paths of the
    PNGs."""
    blend, out_dir = Path(blend).resolve(), Path(out_dir).resolve()
    bpy.ops.wm.open_mainfile(filepath=str(blend))
    build = read_build()
    if overlay and build is None:
        raise ValueError(f"{blend.name} holds no build data to draw an overlay from")
    for type_id, matrix in (pose or {}).items():
        for obj in bpy.data.collections[type_id].objects:
            obj.matrix_world = matrix @ obj.matrix_world
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = SAMPLES
    scene.render.resolution_x, scene.render.resolution_y = WIDTH, HEIGHT
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    objects = base_objects(scene, build)
    lo, hi = bounds(objects)
    cam = camera(scene)
    distances = {view: frame(cam, view, lo, hi) for view in VIEWS}
    ground = setting(scene)
    dress(objects, max(distances.values()))
    ground.data.materials.append(toon("ground", 80, max(distances.values())))
    out_dir.mkdir(parents=True, exist_ok=True)
    paths = []
    for view in views:
        frame(cam, view, lo, hi)
        paths.append(render(scene, out_dir / f"{prefix}-{view}.png"))
    if overlay:
        overlay_objects(scene, build)
        frame(cam, "three_quarter", lo, hi)
        paths.append(render(scene, out_dir / f"{prefix}-overlay.png"))
    return paths


def render_preview(design, folder, prefix, copied, target, eyes):
    """Renders the uncut model a base script holds in the scene, before
    BaseBuild.finish, with Eevee under a plain sky and sun on a grey floor, for
    review while modelling: <folder>/<prefix>-<name>.png for each (name, eye)
    in eyes, looking from eye at target (Godot points). Each copied type, given
    as (type, cell) pairs (a wheeled base's wheels), is modelled once, at its
    cell facing -z; its other placements in design are drawn as copies. With
    none copied every type is drawn where it is modelled. The folder is made
    absolute first: Blender reads a relative output path its own way. Returns
    the paths of the PNGs."""
    folder = Path(folder).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    world = bpy.data.worlds.new("preview")
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.45, 0.5, 0.58, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(35))
    scene.collection.objects.link(sun)
    floor_bm = bm_box((-20, -0.02, -20), (20, 0.0, 20))
    floor = bpy.data.objects.new("floor", bpy.data.meshes.new("floor"))
    floor_bm.to_mesh(floor.data)
    floor_bm.free()
    floor.data.materials.append(make_material("floor", (0.36, 0.37, 0.38), 0.0, 0.8))
    scene.collection.objects.link(floor)
    modelled = {type_id: tuple(cell) for type_id, cell in copied}
    for placement in design:
        cell = modelled.get(placement["type"])
        if cell is None or (tuple(placement["cell"]) == cell and tuple(placement["facing"]) == FORWARD):
            continue
        matrix = copy_matrix(cell, placement)
        for obj in list(bpy.data.collections[placement["type"]].objects):
            copy = obj.copy()
            copy.matrix_world = matrix @ obj.matrix_world
            scene.collection.objects.link(copy)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 50
    scene.collection.objects.link(cam)
    scene.camera = cam
    aim = b(*target)
    paths = []
    for name, eye in eyes:
        cam.location = b(*eye)
        cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
        paths.append(render(scene, folder / f"{prefix}-{name}.png"))
    return paths


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = [a for a in args if not a.startswith("--")]
    if len(names) != 3:
        print("usage: blender -b --factory-startup -P cel_preview.py -- <blend> <out_dir> <prefix> [--overlay]")
        sys.exit(2)
    render_views(names[0], names[1], names[2], overlay="--overlay" in args)
    sys.exit(0)


if __name__ == "__main__":
    run_main(main)
