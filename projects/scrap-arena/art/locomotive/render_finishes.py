"""Render the locomotive's three finishes (#77) from its cube models.

  blender -b --factory-startup -P art/locomotive/render_finishes.py -- <preset folder> <out folder>

The base is put together again from the cube models and the layout, so the
pictures show what was cut and verified. The faces the cut leaves inside the
machine are taken out and the seams welded, or the preset's edge wear would
draw every cube. The .blend gives only the names of the
parts, to find the panels L1 takes from another machine. Models and .blend come
from the asset store. The preset folder holds kit.py, the studio's render
preset, which is a draft and not in the repository.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "shared"))
from base_pipeline import CELL, TO_BLENDER, facing_matrix, place_point, run_main  # noqa: E402

SAMPLES = 96
SIZE = (1600, 1000)
# Turn of the machine in degrees, camera, target, lens. The preset's room and light never move.
VIEWS = {"front": (38, (2.2, 8.95, 4.4), (0, 0, 2.0), 31),
         "side": (90, (0.6, 8.95, 3.4), (0, 0, 2.05), 30),
         "rear": (218, (2.2, 8.95, 4.6), (0, 0, 2.0), 31)}
# The pilot reaches further than the bunker: this puts the machine's middle over the origin.
CENTRE = Matrix.Translation((0.0, -0.65, 0.0))
# The owner's colours: Scavenger ochre and red primer.
OCHRE, PRIMER = "#b07d2c", "#7d3527"
# L1 is scrap: these parts come from other machines, in a stolen grey-green.
STOLEN = ("loco_cab.lower_walls", "loco_boiler.door", "loco_boiler.sand_dome_base", "loco_cab.bunker",
          "loco_chassis.drums", "loco_chassis.buffer_beam")


def source_parts():
    """A tree over the surface of every part in the .blend, and the part's name
    for each of its faces."""
    with bpy.data.libraries.load(str(HERE / "locomotive.blend")) as (have, want):
        want.objects = list(have.objects)
    parts = [o for o in want.objects if o.type == "MESH" and not o.hide_render
             and not any(word in o.name for word in ("occupancy", "proxy"))]
    for part in parts:
        bpy.context.scene.collection.objects.link(part)
    graph = bpy.context.evaluated_depsgraph_get()
    points, faces, names = [], [], []
    for part in parts:
        solid = part.evaluated_get(graph)
        mesh = solid.to_mesh()
        start = len(points)
        points += [solid.matrix_world @ v.co for v in mesh.vertices]
        for polygon in mesh.polygons:
            faces.append([start + i for i in polygon.vertices])
            names.append(part.name)
        solid.to_mesh_clear()
    for part in want.objects:
        bpy.data.objects.remove(part)
    return BVHTree.FromPolygons(points, faces), names


def weld(pieces):
    """One object from the cubes of one placement, closed again where the cut
    went through: dropped triangles stay missing."""
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in pieces:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    whole = pieces[0]
    inside = {i for i, slot in enumerate(whole.material_slots) if slot.material.name.split(".")[0] == "cut"}
    shape = bmesh.new()
    shape.from_mesh(whole.data)
    bmesh.ops.delete(shape, geom=[f for f in shape.faces if f.material_index in inside], context="FACES")
    bmesh.ops.remove_doubles(shape, verts=shape.verts, dist=0.0005)
    shape.to_mesh(whole.data)
    shape.free()
    return whole


def cut_base():
    """The base's cubes, each at its place, the wheel's at all six places,
    one object for each placement."""
    layout = json.loads((HERE / "locomotive_layout.json").read_text(encoding="utf-8"))
    scene = bpy.context.scene
    machine = []
    for type_id in layout["types"]:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(HERE / "models" / f"{type_id}.glb"))
        cubes = [o for o in bpy.data.objects if o not in before]
        for placement in (p for p in layout["design"] if p["type"] == type_id):
            turn = (TO_BLENDER @ facing_matrix(placement["facing"]) @ TO_BLENDER.transposed()).to_4x4()
            pieces = []
            for cube in cubes:
                # A cube is named cell_x_y_z and modelled about its own centre.
                cell = Vector(int(n) for n in cube.name.split(".")[0].split("_")[1:])
                centre = place_point(placement, (cell + Vector((0.5, 0.5, 0.5))) * CELL)
                twin = cube.copy()
                twin.data = cube.data.copy()
                twin.matrix_world = Matrix.Translation(TO_BLENDER @ centre) @ turn
                scene.collection.objects.link(twin)
                pieces.append(twin)
            machine.append(weld(pieces))
        for cube in cubes:
            bpy.data.objects.remove(cube)
    bpy.context.view_layer.update()
    return machine


def stolen_faces(machine, tree, names):
    """(object, face) of every painted face that lies on a stolen part."""
    found = []
    for obj in machine:
        for polygon in obj.data.polygons:
            material = obj.data.materials[polygon.material_index].name.split(".")[0]
            if material not in ("paint", "panel"):
                continue
            hit = tree.find_nearest(obj.matrix_world @ polygon.center)
            if hit[2] is not None and names[hit[2]].startswith(STOLEN):
                found.append((obj, polygon.index))
    return found


def finish(kit, name):
    """Puts a finish into the preset's table: (kind, colour, roughness, worn edge, rust, dust) by slot."""
    if name == "l2":
        # Clean industrial: the preset's machine kept in order, in the industrial greys.
        kit.GREYS[name], kit.PALE[name], kit.CHIP[name] = dict(kit.GREYS["A"]), kit.PALE["A"], kit.CHIP["A"]
        return
    chips, rust, dust = {"l1": (0.9, 0.85, 0.85), "l3": (0.1, 0.0, 0.08)}[name]
    kit.GREYS[name] = {
        "paint": ("paint", OCHRE, 0.48, chips, rust, dust),
        "panel": ("paint", PRIMER, 0.5, chips, rust, dust),
        "patch": ("paint", "#6f7f77", 0.55, chips, rust, dust),
        "steel": ("iron", "#55585a", 0.44, 0.35, min(1, rust * 0.55), dust * 0.8),
        "track": ("iron", "#2b2c2e", 0.52, 0.5, min(1, rust * 0.7), 0.55),
        "accent": ("iron", "#a67c3c", 0.36, 0.3, rust * 0.3, dust * 0.55),
        "rubber": ("rubber", "#1f1f20", 0.78, 0, 0, 0.7),
        "glass": ("glass", "#16232a", 0.06, 0, 0, 0.25),
        "marking": ("paint", "#c9c2ae", 0.5, 0.3, 0, 0.2),
        "cut": kit.GREYS["A"]["cut"],
    }
    # Pale worn edges, and how much paint chips: (pull of an edge, limit; higher, fewer chips).
    kit.PALE[name], kit.CHIP[name] = {"l1": (0.55, (0.42, 0.60)), "l3": (0.08, (0.02, 0.86))}[name]


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) != 2:
        print("usage: blender -b --factory-startup -P render_finishes.py -- <preset folder> <out folder>")
        sys.exit(2)
    preset, out = Path(args[0]).resolve(), Path(args[1]).resolve()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tree, names = source_parts()
    machine = cut_base()
    stolen = stolen_faces(machine, tree, names)
    sys.path.insert(0, str(preset))
    import kit  # builds the room and its light round the origin

    plain = {obj: [slot.material for slot in obj.material_slots] for obj in machine}
    indices = {obj: [p.material_index for p in obj.data.polygons] for obj in machine}
    patch = bpy.data.materials.new("patch")
    patched = {}
    for obj, face in stolen:
        patched.setdefault(obj, []).append(face)
    placed = {obj: CENTRE @ obj.matrix_world for obj in machine}

    camera = bpy.data.objects.new("study_cam", bpy.data.cameras.new("study_cam"))
    kit.S.collection.objects.link(camera)
    kit.S.camera = camera
    kit.engine(SAMPLES)
    render = kit.S.render
    (render.resolution_x, render.resolution_y), render.resolution_percentage = SIZE, 100
    render.image_settings.file_format = "PNG"
    out.mkdir(parents=True, exist_ok=True)
    for name in ("l1", "l2", "l3"):
        finish(kit, name)
        for obj in machine:
            mesh = obj.data
            while len(mesh.materials) > len(plain[obj]):
                mesh.materials.pop()
            for slot, material in zip(obj.material_slots, plain[obj]):
                slot.link, slot.material = "DATA", material
            for polygon, index in zip(mesh.polygons, indices[obj]):
                polygon.material_index = index
        if name == "l1":
            for obj, faces in patched.items():
                obj.data.materials.append(patch)
                for face in faces:
                    obj.data.polygons[face].material_index = len(obj.data.materials) - 1
        kit.player(machine, name)
        for view, (turn, eye, target, lens) in VIEWS.items():
            for obj in machine:
                obj.matrix_world = Matrix.Rotation(math.radians(turn), 4, "Z") @ placed[obj]
            camera.location, camera.data.lens = eye, lens
            kit.aim(camera, target)
            render.filepath = str(out / f"locomotive-{name}-{view}.png")
            bpy.ops.render.render(write_still=True)
            print(f"rendered {render.filepath}")
    print(f"stolen faces in l1: {len(stolen)}")


if __name__ == "__main__":
    run_main(main)
