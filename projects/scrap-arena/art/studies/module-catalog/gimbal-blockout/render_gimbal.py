"""Render two evidence views from the existing C50 file without changing it."""

import math
from pathlib import Path

import bpy
from mathutils import Vector


HERE = Path(__file__).resolve().parent
EVIDENCE = HERE / 'evidence'


def write(scene, name):
    scene.render.filepath = str(EVIDENCE / name)
    bpy.ops.render.render(write_still=True)


bpy.ops.wm.open_mainfile(filepath=str(HERE / 'models/C50.blend'))
EVIDENCE.mkdir(exist_ok=True)
scene = bpy.context.scene
scene.frame_set(1)
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.image_settings.file_format = 'PNG'
shade = scene.display.shading
shade.color_type = 'MATERIAL'
shade.light = 'STUDIO'
shade.show_shadows = True
shade.show_cavity = True
shade.cavity_type = 'BOTH'
shade.background_type = 'WORLD'
scene.world = bpy.data.worlds.new('Evidence World')
scene.world.color = (.10, .13, .17)
scene.render.resolution_percentage = 100

sensor = scene.camera
overview = bpy.data.objects.new('Evidence Camera', bpy.data.cameras.new('Evidence Camera'))
bpy.context.collection.objects.link(overview)
overview.location = (2.1, 4.7, 2.6)
overview.rotation_euler = (Vector((0, 0, 1.02)) - overview.location).to_track_quat('-Z', 'Y').to_euler()
overview.data.type = 'ORTHO'
overview.data.ortho_scale = 3.18
scene.camera = overview
scene.render.resolution_x = 1000
scene.render.resolution_y = 840
write(scene, 'C50-assembly.png')

scene.camera = sensor
control = bpy.data.objects['C50_Controls']
control.animation_data_clear()
control['Yaw degrees'], control['Pitch degrees'] = 90.0, -60.0
control.update_tag()
bpy.context.view_layer.update()
scene.render.resolution_x = 1000
scene.render.resolution_y = round(1000 * math.tan(math.radians(18)) / math.tan(math.radians(25)))
write(scene, 'C50-optical-obstruction.png')
