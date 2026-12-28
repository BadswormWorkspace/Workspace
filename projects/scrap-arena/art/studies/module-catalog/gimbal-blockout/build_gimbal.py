"""Build the editable C50 gantry and camera rig with Blender's local API."""

import importlib.util
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
spec = importlib.util.spec_from_file_location('blockout_parts', HERE.parent / 'carriage-blockouts/build_blockouts.py')
parts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(parts)

YAW_CENTER = (0, 1.13, 0)
PITCH_OFFSET = (0, .52, 0)
LENS_POINT = (0, 0, -.345)
LIMITS = {'yaw': [-120, 120], 'pitch': [-60, 60]}
FOV_DEG = [50, 36]
DEMO = [(1, 0, 0), (31, -95, -42), (61, -120, 60), (91, 120, 60), (121, 95, -42), (151, 0, 0)]


def build_fixed(root):
    fixed = parts.group('C50_fixed', root)
    box, tube, port, couple = parts.box, parts.tube, parts.port, parts.coupling
    box('fixture_deck', (0, .075, 0), (1.50, .15, .84), fixed, 'fixture')
    for label, x in [('left', -.56), ('right', .56)]:
        host = port('deck_' + label, (x, .23, 0), (0, 1, 0), (0, 0, -1), fixed)
        guest = port('gantry_' + label, (x, .27, 0), (0, -1, 0), (0, 0, 1), fixed)
        couple('coupler_' + label, host, guest, fixed)
        box('gantry_leg_' + label, (x, .6075, 0), (.17, .525, .20), fixed, 'fixed')
        # A gusset that stays behind the lens and shares the fixed assembly.
        box('gantry_corner_' + label, (x*.89, .80, 0), (.25, .16, .205), fixed, 'steel')
    box('gantry_crossbar', (0, .85, 0), (1.31, .13, .22), fixed, 'fixed')
    top = port('gantry_top', (0, .92, 0), (0, 1, 0), (0, 0, -1), fixed)
    base = port('gimbal_base', (0, .96, 0), (0, -1, 0), (0, 0, 1), fixed)
    couple('coupler_head', top, base, fixed)
    box('yaw_base_block', (0, 1.032, 0), (.25, .032, .25), fixed, 'fixed')
    tube('yaw_bearing', (0, 1.046, 0), (0, 1.110, 0), .133, .070, fixed, 'steel')
    return fixed


def build_yaw(root):
    yaw = parts.group('J29_yaw', root)
    yaw.location = parts.b(YAW_CENTER)
    box, tube = parts.box, parts.tube
    tube('yaw_shaft', (0, -.075, 0), (0, .063, 0), .055, 0, yaw, 'steel')
    tube('yaw_disk', (0, .002, 0), (0, .056, 0), .142, 0, yaw, 'outer')
    box('yaw_bridge', (0, .076, 0), (.27, .05, .17), yaw, 'outer')
    for direction, label in [(-1, 'left'), (1, 'right')]:
        x = direction*.39
        tube('pitch_bearing_' + label, (x-.05, .52, 0), (x+.05, .52, 0), .105, .056, yaw, 'steel')
        for half, sign in [('lower', -1), ('upper', 1)]:
            box(f'yaw_{half}_{label}', (x, .52+sign*.2525, 0), (.10, .325, .13), yaw, 'outer')
    for label, sign in [('lower', -1), ('upper', 1)]:
        box('yaw_crossbar_' + label, (0, .52+sign*.41, 0), (.88, .095, .13), yaw, 'outer')
    return yaw


def build_pitch(yaw):
    pitch = parts.group('J29_pitch', yaw)
    pitch.location = parts.b(PITCH_OFFSET)
    box, tube = parts.box, parts.tube
    for direction, label in [(-1, 'left'), (1, 'right')]:
        x = direction*.225
        shaft_start, shaft_end = sorted((direction*.215, direction*.445))
        tube('pitch_pin_' + label, (shaft_start, 0, 0), (shaft_end, 0, 0), .043, 0, pitch, 'steel')
        box('cradle_' + label, (x, 0, 0), (.072, .36, .12), pitch, 'inner')
    for label, sign in [('bottom', -1), ('top', 1)]:
        box('cradle_' + label, (0, sign*.155, 0), (.47, .060, .13), pitch, 'inner')
        box('cradle_rear_bridge_' + label, (0, sign*.142, .10), (.46, .058, .13), pitch, 'inner')
    # U30 has its own body in the outliner, parented rigidly to pitch only.
    sensor = parts.group('U30_camera', pitch)
    box('U30_rear_mount', (0, 0, .145), (.32, .30, .055), sensor, 'steel')
    box('U30_housing', (0, 0, -.022), (.34, .24, .33), sensor, 'payload')
    box('U30_brow', (0, .115, -.128), (.37, .045, .18), sensor, 'steel')
    tube('lens_hood', (0, 0, -.20), (0, 0, -.337), .094, .073, sensor, 'inner', steps=48)
    tube('lens_glass', (0, 0, -.328), (0, 0, -.333), .071, 0, sensor, 'glass', steps=48)
    camera = bpy.data.objects.new('U30 Optical Camera', bpy.data.cameras.new('U30 50-degree optical camera'))
    bpy.context.collection.objects.link(camera)
    camera.parent = sensor
    camera.location = parts.b(LENS_POINT)
    camera.rotation_euler = parts.b((0, 0, -1)).to_track_quat('-Z', 'Y').to_euler()
    camera.data.sensor_fit = 'HORIZONTAL'
    camera.data.angle = math.radians(FOV_DEG[0])
    camera.data.clip_start = .01
    camera.data.display_size = .08
    return pitch


def set_controls(root, yaw, pitch):
    control = parts.group('C50_Controls', root)
    control.empty_display_type = 'PLAIN_AXES'
    control.empty_display_size = .04
    for axis, target, component in [('yaw', yaw, 2), ('pitch', pitch, 0)]:
        key = axis.capitalize() + ' degrees'
        control[key] = 0.0
        lower, upper = LIMITS[axis]
        control.id_properties_ui(key).update(min=lower, max=upper, soft_min=lower, soft_max=upper,
                                              description=f'{axis.capitalize()} around local axis in degrees')
        for frame, y, p in DEMO:
            control[key] = float(y if axis == 'yaw' else p)
            control.keyframe_insert(data_path=f'["{key}"]', frame=frame)
        driver = target.driver_add('rotation_euler', component).driver
        value = driver.variables.new()
        value.name = 'degrees'
        value.type = 'SINGLE_PROP'
        value.targets[0].id = control
        value.targets[0].data_path = f'["{key}"]'
        driver.expression = f'min({upper}, max({lower}, degrees)) * pi / 180'
    return control


def setup_scene(control):
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.frame_start, scene.frame_end = 1, 151
    scene.render.fps = 30
    scene.frame_set(1)
    for frame, label in [(1, 'Neutral'), (31, 'Downward view'), (61, 'Left / up'), (91, 'Right / up'), (151, 'Neutral')]:
        scene.timeline_markers.new(label, frame=frame)
    aspect = math.tan(math.radians(25)) / math.tan(math.radians(18))
    scene.render.resolution_x = 1440
    scene.render.resolution_y = round(1440 / aspect)
    scene.camera = bpy.data.objects['U30 Optical Camera']
    bpy.ops.object.select_all(action='DESELECT')
    control.select_set(True)
    bpy.context.view_layer.objects.active = control
    view_direction = parts.b((-1.9, -1.3, 4.5)).to_track_quat('-Z', 'Y')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.region_3d.view_distance = 2.65
                space.region_3d.view_location = parts.b((0, 1.0, 0))
                space.region_3d.view_rotation = view_direction
                space.region_3d.view_perspective = 'ORTHO'
                space.shading.type = 'SOLID'
                space.shading.color_type = 'MATERIAL'
                space.shading.show_cavity = True
                space.shading.cavity_type = 'BOTH'
                space.overlay.show_extras = False
            elif area.type == 'PROPERTIES':
                area.spaces.active.context = 'OBJECT'


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    parts.MATERIALS = {name: parts.material(name, color) for name, color in {
        'fixed': (.16, .23, .28), 'fixture': (.09, .12, .15), 'steel': (.44, .48, .51),
        'outer': (.86, .28, .064), 'inner': (.082, .32, .35), 'payload': (.55, .50, .36),
        'glass': (.095, .11, .26), 'socket': (.26, .30, .34), 'coupler': (.80, .54, .12),
    }.items()}
    root = parts.group('C50', None)
    build_fixed(root)
    yaw = build_yaw(root)
    pitch = build_pitch(yaw)
    setup_scene(set_controls(root, yaw, pitch))
    MODELS.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / 'C50.blend'))
    # The neutral GLB is for inspection and reuse by viewers. The Blender scene
    # carries the demo, optical camera and constrained pose controls.
    bpy.ops.export_scene.gltf(filepath=str(MODELS / 'C50.glb'), export_format='GLB',
                              export_animations=False, export_cameras=False, export_extras=True)
    manifest = {
        'id': 'C50', 'frame': '+X right, +Y up, -Z forward, meters',
        'yaw_center': YAW_CENTER, 'pitch_center_yaw_local': PITCH_OFFSET,
        'optical_origin_pitch_local': LENS_POINT, 'optical_forward_pitch_local': [0, 0, -1],
        'fov_deg_horizontal_vertical': FOV_DEG, 'limits_deg': LIMITS,
        'ports': parts.PORTS, 'couplings': parts.PAIRS,
        'demo_frames_yaw_pitch': DEMO,
        'status': 'experimental kinematic blockout',
    }
    (MODELS / 'C50.json').write_text(json.dumps(manifest, indent=2) + '\n')


if __name__ == '__main__':
    main()
