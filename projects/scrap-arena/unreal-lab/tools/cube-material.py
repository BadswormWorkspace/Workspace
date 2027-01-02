"""Makes /Game/CubeMaterial in the project's copy, before it is packaged (issue #398, window 5).

The trial draws its cubes together, with the engine's plain material. In the editor
Unreal allows that by itself and forgets to save it; a packaged game would draw them
grey. So this copies the material and allows it there. The copy stays in .superpowers/
and is never in Git. run.ps1 -Stage package runs it inside Unreal's editor program.
"""
import unreal

PLAIN = "/Engine/BasicShapes/BasicShapeMaterial"
OURS = "/Game/CubeMaterial"
USE = unreal.MaterialUsage.MATUSAGE_INSTANCED_STATIC_MESHES

if not unreal.EditorAssetLibrary.does_asset_exist(OURS):
    unreal.EditorAssetLibrary.duplicate_asset(PLAIN, OURS)
material = unreal.EditorAssetLibrary.load_asset(OURS)
if material is None:
    raise RuntimeError("the material was not copied")
unreal.MaterialEditingLibrary.set_material_usage(material, USE)
if not unreal.MaterialEditingLibrary.has_material_usage(material, USE):
    raise RuntimeError("the material is still not allowed on cubes drawn together")
if not unreal.EditorAssetLibrary.save_asset(OURS, only_if_is_dirty=False):
    raise RuntimeError("the material was not saved")
unreal.log("cube-material: saved")
