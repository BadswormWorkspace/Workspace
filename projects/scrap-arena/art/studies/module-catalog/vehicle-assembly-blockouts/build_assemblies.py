"""Build C01 and C49 as editable Scrap Arena assemblies in Blender."""

import importlib.util
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
spec = importlib.util.spec_from_file_location('blockout_shapes', HERE.parent / 'carriage-blockouts/build_blockouts.py')
shape = importlib.util.module_from_spec(spec)
spec.loader.exec_module(shape)

PORT_UP = (0, 0, -1)
UP = (0, 1, 0)
DOWN = (0, -1, 0)
FWD = (0, 0, -1)
AFT = (0, 0, 1)
BOX, TUBE, PORT, COUPLE, GROUP = shape.box, shape.tube, shape.port, shape.coupling, shape.group
PALETTE = {
    'fixture': (.125, .17, .20), 'fixed': (.20, .30, .34), 'moving': (.78, .25, .075),
    'steel': (.48, .54, .56), 'coupler': (.78, .53, .125), 'socket': (.31, .35, .37),
    'payload': (.62, .545, .435), 'inset': (.067, .092, .106),
}


def begin(case):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    shape.PARTS.clear()
    shape.PORTS.clear()
    shape.PAIRS.clear()
    shape.MATERIALS = {name: shape.material(name, rgb) for name, rgb in PALETTE.items()}
    return GROUP(case)


def detail_box(name, point, size, owner, finish, bevel=.006, basis=None):
    obj = BOX(name, point, size, owner, finish, basis=basis)
    modifier = obj.modifiers.new('Corner break', 'BEVEL')
    modifier.width = bevel
    modifier.segments = 2
    return obj


def mounted_pair(name, host_owner, guest_owner, point, normal, up):
    host = PORT(name+'_out', point, normal, up, host_owner)
    guest = PORT(name+'_in', Vector(point)+.04*Vector(normal), -Vector(normal), up, guest_owner)
    COUPLE(name, host, guest, host_owner)


def deck(root, case):
    fixed = GROUP(case+'_fixture', root)
    detail_box('fixture_plate', (0,.055,0), (.82,.11,.73), fixed, 'fixture')
    for x in (-.335,.335):
        for z in (-.292,.292):
            TUBE('fixture_fastener', (x,.109,z), (x,.126,z), .027, .011, fixed, 'steel', steps=16)
    return fixed


def elbow(yaw, height, accent):
    """Place stationary supports in the yaw frame and the arm on their axis."""
    support = GROUP('J16_fixed', yaw)
    mounted_pair('yaw_to_elbow', yaw, support, (0,.126,0), UP, PORT_UP)
    detail_box('elbow_base', (0,.243,0), (.34,.053,.29), support, 'fixed')
    leg_height = height-.307
    for side, sign in [('left',-1),('right',1)]:
        x = sign*.161
        detail_box('pivot_support_'+side, (x,.231+leg_height/2,.016), (.072,leg_height,.20), support, 'fixed')
        TUBE('pitch_bearing_'+side, (x-.036,height,0), (x+.036,height,0), .093,.050,support,'steel')
    pitch = GROUP('J16_pitch', yaw)
    pitch.location = shape.b((0,height,0))
    TUBE('pitch_pin', (-.205,0,0), (.205,0,0), .041, 0, pitch, 'steel')
    detail_box('elbow_output_arm', (0,0,-.077), (.235,.167,.235), pitch, accent, bevel=.018)
    return pitch


def c01():
    root = begin('C01')
    fixed = deck(root, 'C01')
    stationary = GROUP('J08_fixed', fixed)
    mounted_pair('fixture_to_J08', fixed, stationary, (0,.19,0), UP, PORT_UP)
    TUBE('J08_stationary_base', (0,.304,0), (0,.370,0), .214,.085,stationary,'fixed', steps=48)
    yaw = GROUP('J08_yaw', root)
    yaw.location = shape.b((0,.384,0))
    TUBE('J08_platter', (0,.004,0), (0,.066,0), .199,0,yaw,'moving', steps=48)
    TUBE('J08_rotor_core', (0,-.052,0), (0,.027,0), .065,0,yaw,'steel')
    pitch = elbow(yaw, .452, 'moving')
    payload = GROUP('W01_visual_pod', pitch)
    mounted_pair('elbow_to_W01', pitch, payload, (0,0,-.262), FWD, UP)
    detail_box('pod_housing', (0,0,-.54), (.313,.225,.33), payload, 'payload', bevel=.022)
    for sign in (-1,1):
        detail_box('pod_side_cover', (sign*.156,.012,-.534), (.026,.182,.233), payload, 'moving', bevel=.009)
    detail_box('pod_front_panel', (0,0,-.709), (.273,.174,.022), payload,'inset', bevel=.009)
    # Original fictional game prop silhouette. The six face details are solid.
    for x in (-.084,0,.084):
        for y in (-.039,.039):
            TUBE('pod_face_detail', (x,y,-.715), (x,y,-.735), .031,0,payload,'steel',steps=16)
            TUBE('pod_face_inset', (x,y,-.733), (x,y,-.738), .020,0,payload,'inset',steps=16)
    for x in (-.094,0,.094):
        detail_box('pod_top_rib', (x,.107,-.546), (.020,.022,.19), payload, 'steel', bevel=.003)
    return root, {
        'name':'Rivet turret mount', 'chain':['J08','J16','W01'], 'host_loadout':'V01',
        'yaw_body':yaw.name, 'pitch_body':pitch.name, 'payload':payload.name,
        'yaw_center_m':[0,.384,0], 'pitch_center_yaw_local_m':[0,.452,0],
        'limits':{'Yaw degrees':[-135,135], 'Pitch degrees':[-10,60]},
        'poses':[[1,0,0],[31,-95,-10],[61,-135,60],[91,135,60],[121,50,12],[151,0,0]],
        'preview':{'Neutral':1, 'Raised':61},
    }


def c49():
    root = begin('C49')
    fixed = deck(root, 'C49')
    pedestal = GROUP('J09_fixed', fixed)
    mounted_pair('fixture_to_J09', fixed, pedestal, (0,.19,0), UP, PORT_UP)
    detail_box('pedestal_foot', (0,.324,0), (.43,.048,.37), pedestal, 'fixed')
    for x in (-.118,.118):
        detail_box('pedestal_pier', (x,.385,0), (.109,.105,.23), pedestal,'steel', bevel=.014)
    TUBE('pedestal_bearing', (0,.43,0), (0,.486,0), .158,.071,pedestal,'fixed', steps=48)
    yaw = GROUP('J09_yaw', root)
    yaw.location = shape.b((0,.500,0))
    TUBE('pedestal_head', (0,.001,0), (0,.063,0), .169,0,yaw,'steel', steps=48)
    TUBE('pedestal_rotor', (0,-.052,0), (0,.024,0), .058,0,yaw,'moving')
    pitch = elbow(yaw, .447, 'moving')
    guide = GROUP('J21_guide', pitch)
    mounted_pair('elbow_to_guide', pitch, guide, (0,0,-.226), FWD, UP)
    guide_rear, guide_front = .345,.945
    guide_center, guide_length = -(guide_rear+guide_front)/2,guide_front-guide_rear
    for axis, orient in [('left',-1),('right',1)]:
        BOX('guide_side_'+axis, (orient*.078,0,guide_center), (.028,.128,guide_length), guide, 'fixed')
    for axis, orient in [('bottom',-1),('top',1)]:
        BOX('guide_face_'+axis, (0,orient*.078,guide_center), (.188,.028,guide_length), guide, 'moving')
    for z in (-.384,-.908):
        for x in (-.091,.091):
            detail_box('guide_exterior_strap', (x,0,z), (.020,.19,.057), guide, 'steel', bevel=.004)
    slider = GROUP('J21_extension', pitch)
    slider_rear, slider_front = .380,1.022
    detail_box('telescopic_inner_stage', (0,0,-(slider_rear+slider_front)/2),
               (.098,.098,slider_front-slider_rear),slider,'steel', bevel=.003)
    tip_z = -1.146
    for label,sign in [('left',-1),('right',1)]:
        x = sign*.060
        detail_box('extension_tip_'+label, (sign*.065,0,-1.004), (.047,.13,.086), slider,'moving', bevel=.008)
        detail_box('tip_fork_'+label, (x,0,-1.061), (.033,.095,.108), slider,'moving', bevel=.006)
        TUBE('tip_hanger_ear_'+label, (x-.018,0,tip_z), (x+.018,0,tip_z), .066,.031,slider,'steel',steps=32)
    payload = GROUP('U19_magnet', slider)
    payload.location = shape.b((0,0,tip_z))
    TUBE('pendant_pin', (-.082,0,0), (.082,0,0), .026,0,payload,'steel',steps=24)
    detail_box('pendant_link', (0,-.2465,0), (.066,.471,.064), payload,'fixed',bevel=.009)
    TUBE('magnet_top_neck', (0,-.460,0), (0,-.507,0), .102,0,payload,'steel')
    TUBE('magnet_shell', (0,-.535,0), (0,-.604,0), .203,0,payload,'moving',steps=48)
    TUBE('magnet_shoulder', (0,-.502,0), (0,-.550,0), .165,0,payload,'fixed',steps=48)
    TUBE('magnet_working_face', (0,-.602,0), (0,-.616,0), .192,.057,payload,'steel',steps=48)
    TUBE('magnet_core', (0,-.597,0), (0,-.614,0), .048,0,payload,'inset')
    for angle in range(0,360,60):
        q = math.radians(angle)
        x,z = .126*math.cos(q),.126*math.sin(q)
        TUBE('magnet_top_fastener', (x,-.503,z), (x,-.492,z), .013,.005,payload,'steel',steps=16)
    return root, {
        'name':'Telescopic salvage reach', 'chain':['J09','J16','J21','U19'], 'host_loadout':'V02',
        'yaw_body':yaw.name, 'pitch_body':pitch.name, 'slide_body':slider.name, 'payload':payload.name,
        'yaw_center_m':[0,.500,0], 'pitch_center_yaw_local_m':[0,.447,0],
        'magnet_pivot_slide_local_m':[0,0,tip_z],
        'guide':{'axial_interval_m':[guide_rear,guide_front], 'slider_interval_retracted_m':[slider_rear,slider_front],
                 'clear_opening_m':.128, 'stage_width_m':.098},
        'limits':{'Yaw degrees':[-110,110], 'Pitch degrees':[0,55], 'Extension m':[0,.42]},
        'poses':[[1,0,0,0],[31,-75,22,.20],[61,42,35,.42],[91,100,55,.42],[121,58,8,.16],[151,0,0,0]],
        'preview':{'Retracted':1, 'Extended':61},
    }


def drive(obj, path, axis, control, key, limits, factor=1):
    driver = obj.driver_add(path, axis).driver
    value = driver.variables.new()
    value.name = 'p'
    value.type = 'SINGLE_PROP'
    value.targets[0].id = control
    value.targets[0].data_path = f'["{key}"]'
    low, high = limits
    driver.expression = f'min({high}, max({low}, p)) * {factor:.16g}'


def controls(root, config):
    rig = GROUP(root.name+'_Controls', root)
    limits = config['limits']
    channels = ['Yaw degrees','Pitch degrees'] + (['Extension m'] if 'slide_body' in config else [])
    for i, key in enumerate(channels):
        rig[key] = 0.0
        low, high = limits[key]
        rig.id_properties_ui(key).update(min=low,max=high,soft_min=low,soft_max=high)
        for frame, *pose in config['poses']:
            rig[key] = float(pose[i])
            rig.keyframe_insert(data_path=f'["{key}"]', frame=frame)
    drive(bpy.data.objects[config['yaw_body']], 'rotation_euler', 2, rig, 'Yaw degrees', limits['Yaw degrees'], math.pi/180)
    drive(bpy.data.objects[config['pitch_body']], 'rotation_euler', 0, rig, 'Pitch degrees', limits['Pitch degrees'], math.pi/180)
    if 'slide_body' in config:
        drive(bpy.data.objects[config['slide_body']], 'location', 1, rig, 'Extension m', limits['Extension m'])
        drive(bpy.data.objects[config['payload']], 'rotation_euler', 0, rig, 'Pitch degrees', limits['Pitch degrees'], -math.pi/180)
    return rig


def save_and_render(case, builder):
    root, config = builder()
    rig = controls(root, config)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 1, 151
    for label, frame in config['preview'].items():
        scene.timeline_markers.new(label, frame=frame)
    scene.frame_set(1)
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.region_3d.view_distance = 2.85 if case == 'C49' else 2.4
                space.region_3d.view_location = shape.b((0,.75,-.30) if case == 'C49' else (0,.48,-.10))
                space.region_3d.view_rotation = shape.b((-2.0,-1.55,3.8)).to_track_quat('-Z','Y')
                space.region_3d.view_perspective = 'ORTHO'
                space.shading.color_type = 'MATERIAL'
                space.shading.show_cavity = True
                space.overlay.show_extras = False
            elif area.type == 'PROPERTIES':
                area.spaces.active.context = 'OBJECT'
    MODELS.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / f'{case}.blend'))
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f'{case}.glb'), export_format='GLB',
                              export_animations=False, export_extras=True, export_apply=True)
    config.update(id=case, frame='+X right, +Y up, -Z forward, meters', ports=shape.PORTS, couplings=shape.PAIRS)
    (MODELS / f'{case}.json').write_text(json.dumps(config,indent=2)+'\n')
    render(scene, case, config)


def render(scene, case, config):
    evidence = HERE / 'evidence'
    evidence.mkdir(exist_ok=True)
    observer = bpy.data.objects.new('Evidence Camera', bpy.data.cameras.new('Evidence Camera'))
    bpy.context.collection.objects.link(observer)
    observer.location = shape.b((2.35,2.7,-4.05))
    target = shape.b((0,.74,-.30) if case == 'C49' else (0,.53,-.19))
    observer.rotation_euler = (target-observer.location).to_track_quat('-Z','Y').to_euler()
    observer.data.type = 'ORTHO'
    observer.data.ortho_scale = 2.70 if case == 'C49' else 1.65
    scene.camera = observer
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.world = bpy.data.worlds.new('Studio World')
    scene.world.color = (.13,.17,.21)
    shade = scene.display.shading
    shade.background_type = 'WORLD'
    shade.color_type = 'MATERIAL'
    shade.light = 'STUDIO'
    shade.show_cavity = True
    shade.cavity_type = 'BOTH'
    shade.show_shadows = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 840
    scene.render.resolution_percentage = 100
    for label, frame in config['preview'].items():
        scene.frame_set(frame)
        scene.render.filepath = str(evidence / f'{case}-{label.lower()}.png')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    for asset, build in [('C01',c01),('C49',c49)]:
        save_and_render(asset, build)
