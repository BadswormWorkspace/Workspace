"""Brings the game's shapes into the project's copy, a mesh for each cube (issues #491 and #495).

run.ps1 -Stage model and -Stage machines run it inside Unreal's editor program. SCRAP_MODEL_LIST
in the environment is a JSON file with a list: for each part its name, its .glb, and where to
write what is in Unreal afterwards. The .glb files are only read.
What it makes is under /Game/Models/<part>/, in .superpowers/, and never in Git.
It judges nothing: tools/check-model.mjs compares what it writes with the source.
"""
import json
import os
import re

import unreal

CELL = re.compile(r"cell_\d+_\d+_\d+$")
ASSETS = unreal.EditorAssetLibrary


def make_pipelines():
    """Each mesh by itself, with the normals of the source, and its materials."""
    generic = unreal.InterchangeGenericAssetsPipeline()
    common = generic.get_editor_property("common_meshes_properties")
    common.set_editor_property("force_all_mesh_as_type", unreal.InterchangeForceMeshType.IFMT_STATIC_MESH)
    common.set_editor_property("recompute_normals", False)
    meshes = generic.get_editor_property("mesh_pipeline")
    meshes.set_editor_property("combine_static_meshes_behavior", unreal.InterchangeCombineStaticMeshesBehavior.DO_NOT_COMBINE)
    # The plain boxes stay what shots and bodies meet.
    meshes.set_editor_property("collision", False)
    meshes.set_editor_property("build_nanite", False)
    meshes.set_editor_property("generate_lightmap_u_vs", False)
    generic.get_editor_property("material_pipeline").set_editor_property("import_materials", True)
    stack = unreal.InterchangePipelineStackOverride()
    stack.add_pipeline(generic)
    stack.add_pipeline(unreal.InterchangeGLTFPipeline())
    return stack


def bring_in(folder, source):
    stack = make_pipelines()
    how = unreal.ImportAssetParameters()
    how.set_editor_property("is_automated", True)
    how.set_editor_property("replace_existing", True)
    how.set_editor_property("override_pipelines", stack.get_editor_property("override_pipelines"))
    manager = unreal.InterchangeManager.get_interchange_manager_scripted()
    made = manager.import_asset(folder, unreal.InterchangeManager.create_source_data(source), how)
    if not made:
        raise RuntimeError(f"nothing was imported from {source}")


def points_of(mesh):
    """Every point of the mesh as it was imported, in centimetres."""
    shape = mesh.get_static_mesh_description(0)
    wanted = shape.get_vertex_count()
    points = []
    index = 0
    # The numbers of the points may have gaps.
    while len(points) < wanted and index < wanted * 4:
        one = unreal.VertexID(index)
        if shape.is_vertex_valid(one):
            at = shape.get_vertex_position(one)
            points.append([at.x, at.y, at.z])
        index += 1
    if len(points) != wanted:
        raise RuntimeError(f"{mesh.get_name()}: {len(points)} points found of {wanted}")
    return points


def name_by_cell(folder):
    """The game looks for cell_x_y_z: an importer may put the file's name before it."""
    for path in ASSETS.list_assets(folder):
        asset = ASSETS.load_asset(path)
        cell = CELL.search(asset.get_name()) if isinstance(asset, unreal.StaticMesh) else None
        wanted = f"{folder}/{cell.group(0)}" if cell else None
        if wanted and asset.get_path_name() != f"{wanted}.{cell.group(0)}" and not ASSETS.does_asset_exist(wanted):
            if not ASSETS.rename_asset(path, wanted):
                raise RuntimeError(f"{path} could not be renamed")


def describe(part, folder):
    found = {"part": part, "meshes": [], "others": []}
    for path in ASSETS.list_assets(folder):
        asset = ASSETS.load_asset(path)
        if isinstance(asset, unreal.StaticMesh):
            slots = asset.get_editor_property("static_materials")
            looks = [slot.get_editor_property("material_interface") for slot in slots]
            found["meshes"].append({
                "name": asset.get_name(),
                "points": points_of(asset),
                "slots": [str(slot.get_editor_property("material_slot_name")) for slot in slots],
                "materials": [look.get_name() if look else None for look in looks],
            })
        # What a renamed mesh leaves behind has no class of its own in Python.
        elif not isinstance(asset, unreal.MaterialInterface) and not (asset and asset.get_class().get_name() == "ObjectRedirector"):
            found["others"].append(f"{asset.get_class().get_name()} {path}" if asset else path)
    return found


with open(os.environ["SCRAP_MODEL_LIST"], encoding="utf-8-sig") as file:
    wanted = json.load(file)
for each in wanted:
    home = f"/Game/Models/{each['part']}"
    bring_in(home, each["source"])
    name_by_cell(home)
    with open(each["out"], "w", encoding="utf-8") as file:
        json.dump(describe(each["part"], home), file)
    if not ASSETS.save_directory(home, only_if_is_dirty=False):
        raise RuntimeError(f"{each['part']} was imported and not saved")
unreal.log(f"import-model: saved {len(wanted)}")
