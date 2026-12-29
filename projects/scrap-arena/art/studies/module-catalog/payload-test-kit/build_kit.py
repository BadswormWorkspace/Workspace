"""Create reusable utility models and two local attachment tests in Blender."""

import importlib.util
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
EVIDENCE = HERE / 'evidence'
ORIGINAL = HERE.parent / 'vehicle-assembly-blockouts'
spec = importlib.util.spec_from_file_location('assemblies', ORIGINAL / 'build_assemblies.py')
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)
shape = a.shape
BOX, DETAIL, TUBE, PORT, GROUP = a.BOX, a.detail_box, a.TUBE, a.PORT, a.GROUP
CRATE_TOP = .220
BIN_FLOOR = .065
PICK = (-42, 0, .16)
DROP = (53, 0, .26)
PICK_FRAME, DROP_FRAME, RELEASE_FRAME = 26, 116, 123
POSES = [(1,-42,25,.16),(PICK_FRAME,*PICK),(32,*PICK),(57,-42,34,.16),
         (88,53,34,.26),(DROP_FRAME,*DROP),(RELEASE_FRAME,*DROP),(151,53,23,.26)]


def load_materials():
    shape.PORTS.clear()
    shape.PAIRS.clear()
    shape.PARTS.clear()
    palette = dict(a.PALETTE, amber=(.94,.72,.24), glass=(.06,.22,.29), blue=(.20,.43,.48))
    shape.MATERIALS = {name:bpy.data.materials.get(name) or shape.material(name,c) for name,c in palette.items()}


def utility(name, parent=None):
    root = GROUP(name, parent)
    root['module_id'] = name[:3]
    root['frame'] = '+X right, +Y up, -Z forward'
    return root


def u29(parent=None):
    root = utility('U29_Searchlight',parent)
    PORT('U29_rear_input',(0,0,0),a.AFT,a.UP,root)
    DETAIL('lamp_mount',(0,0,-.1255),(.194,.178,.093),root,'fixed')
    TUBE('lamp_rear_can',(0,0,-.130),(0,0,-.251),.127,0,root,'fixed',steps=48)
    TUBE('lamp_bezel',(0,0,-.243),(0,0,-.299),.143,.112,root,'steel',steps=48)
    TUBE('lamp_lens',(0,0,-.283),(0,0,-.288),.109,0,root,'amber',steps=48)
    for y in (-.053,0,.053):
        DETAIL('lamp_lens_guard',(0,y,-.294),(.191,.013,.012),root,'inset',bevel=.004)
    for sign in (-1,1):
        DETAIL('lamp_side_cheek',(sign*.116,.001,-.203),(.052,.15,.13),root,'moving',bevel=.012)
    DETAIL('lamp_top_visor',(0,.126,-.244),(.19,.035,.15),root,'moving',bevel=.011)
    return root


def u27(parent=None):
    root = utility('U27_Range_Sensor',parent)
    PORT('U27_rear_input',(0,0,0),a.AFT,a.UP,root)
    DETAIL('sensor_mount',(0,-.006,-.117),(.203,.182,.076),root,'fixed')
    DETAIL('sensor_stalk',(0,.032,-.147),(.079,.175,.094),root,'steel',bevel=.006)
    DETAIL('sensor_head',(0,.104,-.209),(.270,.124,.147),root,'payload',bevel=.015)
    DETAIL('sensor_brow',(0,.165,-.217),(.274,.027,.154),root,'moving',bevel=.007)
    DETAIL('sensor_face',(0,.104,-.283),(.226,.085,.014),root,'inset',bevel=.007)
    for x in (-.068,.011):
        TUBE('range_optic_ring',(x,.103,-.290),(x,.103,-.309),.033,.026,root,'steel',steps=24)
        TUBE('range_optic',(x,.103,-.291),(x,.103,-.300),.024,0,root,'glass',steps=24)
    DETAIL('status_lens',(.079,.103,-.294),(.034,.026,.008),root,'amber',bevel=.004)
    return root


def u18(parent=None):
    root = utility('U18_Salvage_Crate',parent)
    DETAIL('crate_body',(0,.095,0),(.302,.178,.226),root,'fixed',bevel=.014)
    DETAIL('crate_bottom',(0,.011,0),(.309,.022,.236),root,'inset',bevel=.006)
    DETAIL('crate_lid',(0,.188,0),(.314,.040,.240),root,'payload',bevel=.010)
    DETAIL('crate_pickup_plate',(0,.214,0),(.156,.012,.136),root,'steel',bevel=.003)
    for x in (-.101,.101):
        DETAIL('front_latch',(x,.164,-.119),(.031,.050,.023),root,'steel',bevel=.005)
        DETAIL('back_strap',(x,.116,.111),(.035,.13,.025),root,'steel',bevel=.004)
    for sign in (-1,1):
        DETAIL('crate_side_grip',(sign*.145,.111,0),(.047,.031,.107),root,'steel',bevel=.006)
    return root


def u20(parent=None):
    root = utility('U20_Salvage_Bin',parent)
    DETAIL('bin_foot',(0,.020,0),(.565,.040,.452),root,'fixed',bevel=.009)
    BOX('bin_interior_floor',(0,.0475,0),(.561,.035,.429),root,'inset')
    faces = [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    for side in (-1,1):
        for axis in ('side','end'):
            # Wall solids taper outward and leave the full bin opening clear.
            span0,span1 = (.199,.247) if axis=='side' else (.267,.313)
            distance0,distance1 = (.267,.313) if axis=='side' else (.199,.247)
            vertices = []
            for y,span,distance in ((.058,span0,distance0),(.263,span1,distance1)):
                for flank,edge in ((0,-1),(.025,-1),(.025,1),(0,1)):
                    x,z = side*(distance+flank),edge*span
                    vertices.append((x,y,z) if axis=='side' else (z,y,x))
            mesh = shape.mesh('bin_'+axis+('_left' if side<0 else '_right'),vertices,faces,root,'moving')
            wall = bmesh.new()
            wall.from_mesh(mesh.data)
            bmesh.ops.recalc_face_normals(wall, faces=list(wall.faces))
            wall.to_mesh(mesh.data)
            wall.free()
            # Rectangular collars keep the mounting plane separate from the lip.
            if axis=='side':
                DETAIL('bin_side_rib',(side*.287,.118,0),(.04,.087,.11),root,'steel',bevel=.004)
    return root


BUILDERS = {'U29':u29,'U27':u27,'U18':u18,'U20':u20}


def stage_view(center, distance, direction=(-2.0,-1.4,3.8)):
    look = shape.b(direction).to_track_quat('-Z','Y')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.region_3d.view_location = shape.b(center)
                space.region_3d.view_distance = distance
                space.region_3d.view_rotation = look
                space.region_3d.view_perspective = 'ORTHO'
                space.shading.color_type = 'MATERIAL'
                space.shading.show_cavity = True
                space.overlay.show_extras = False


def select(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def export_selection(root, path):
    select(root)
    for obj in root.children_recursive:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True,
                              export_animations=False, export_apply=True, export_extras=True)


def render_views(scene, shots):
    evidence_camera = bpy.data.objects.new('Test Evidence Camera',bpy.data.cameras.new('Test Evidence Camera'))
    bpy.context.collection.objects.link(evidence_camera)
    scene.camera = evidence_camera
    evidence_camera.data.type = 'ORTHO'
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.world = bpy.data.worlds.new('Studio World')
    scene.world.color = (.14,.18,.22)
    shade = scene.display.shading
    shade.background_type,shade.color_type,shade.light = 'WORLD','MATERIAL','STUDIO'
    shade.show_cavity = shade.show_shadows = True
    shade.cavity_type = 'BOTH'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 1200,900,100
    for name,frame,camera,target,scale in shots:
        scene.frame_set(frame)
        evidence_camera.location = shape.b(camera)
        evidence_camera.rotation_euler = (shape.b(target)-evidence_camera.location).to_track_quat('-Z','Y').to_euler()
        evidence_camera.data.ortho_scale = scale
        scene.render.filepath = str(EVIDENCE / (name+'.png'))
        bpy.ops.render.render(write_still=True)


def kit():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    load_materials()
    scene = bpy.context.scene
    scene.name = 'Reusable payload kit'
    scene.unit_settings.system = 'METRIC'
    roots = []
    shelf = {'U29':(-.61,.143,-.30), 'U27':(.52,.087,-.30),
             'U18':(-.61,0,.32), 'U20':(.52,0,.32)}
    for name,builder in BUILDERS.items():
        model = builder()
        collection = bpy.data.collections.new(model.name)
        scene.collection.children.link(collection)
        for obj in [model,*model.children_recursive]:
            for previous in list(obj.users_collection):
                previous.objects.unlink(obj)
            collection.objects.link(obj)
        export_selection(model,MODELS / f'{name}.glb')
        roots.append(model)
    for model in roots:
        model.location = shape.b(shelf[model['module_id']])
    select(roots[0])
    stage_view((0,.12,0),2.6)
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / 'Utility_Test_Kit.blend'))
    render_views(scene,[('utility-kit',1,(1.8,2.1,-3.0),(0,.12,0),2.24)])
    manifest = {
        'frame':'+X right, +Y up, -Z forward, meters',
        'modules': {name: {'collection':model.name,'neutral_glb':name+'.glb',
                           'inputs':[p for p in shape.PORTS if p['owner']==model.name]}
                    for name,model in zip(BUILDERS,roots)},
        'notes': {'U29':'rear-mounted searchlight variant','U27':'compact range mast with rear input',
                  'U18':'loose test cargo with centered steel pickup pad','U20':'open bin with editable walls and floor'},
    }
    (MODELS / 'kit-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')


def open_rig(case):
    bpy.ops.wm.open_mainfile(filepath=str(ORIGINAL / f'models/{case}.blend'))
    bpy.context.preferences.filepaths.save_version = 0
    load_materials()
    return bpy.context.scene


def fit_head(name):
    scene = open_rig('C01')
    scene.name = f'C01 · {name} attachment test'
    old = bpy.data.objects['W01_visual_pod']
    for obj in [*old.children_recursive,old]:
        bpy.data.objects.remove(obj,do_unlink=True)
    yaw_pitch = bpy.data.objects['J16_pitch']
    host = bpy.data.objects['elbow_to_W01_out']
    head = BUILDERS[name](yaw_pitch)
    head.location = host.location + shape.b((0,0,-.04))
    select(bpy.data.objects['C01_Controls'])
    stage_view((0,.48,-.10),2.4)
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / f'C01-{name}-test.blend'))
    render_views(scene,[(f'C01-{name}-test',1,(1.85,1.8,-3.2),(0,.51,-.14),1.77)])


def set_interpolation(obj, mode):
    data = obj.animation_data
    for layer in data.action.layers:
        for strip in layer.strips:
            bag = strip.channelbag(data.action_slot)
            if bag:
                for channel in bag.fcurves:
                    for key in channel.keyframe_points:
                        key.interpolation = mode


def use_pose_keys(controls):
    controls.animation_data_clear()
    for frame,*pose in POSES:
        for name,value in zip(('Yaw degrees','Pitch degrees','Extension m'),pose):
            controls[name] = float(value)
            controls.keyframe_insert(data_path=f'["{name}"]', frame=frame)
    set_interpolation(controls, 'LINEAR')


def station_height(magnet):
    face = bpy.data.objects['magnet_working_face']
    return min((face.matrix_world @ vertex.co).z for vertex in face.data.vertices) - magnet.matrix_world.translation.z


def salvage_cycle():
    scene = open_rig('C49')
    scene.name = 'C49 · Pick and place utility test'
    controls = bpy.data.objects['C49_Controls']
    use_pose_keys(controls)
    magnet = bpy.data.objects['U19_magnet']
    scene.frame_set(PICK_FRAME)
    cargo_socket = GROUP('Crate capture frame',magnet)
    cargo_socket.location = shape.b((0,station_height(magnet)-CRATE_TOP,0))
    bpy.context.view_layer.update()
    pickup = cargo_socket.matrix_world.copy()
    scene.frame_set(DROP_FRAME)
    release = cargo_socket.matrix_world.copy()
    assert abs(pickup.translation.z-release.translation.z) < 1e-5
    base = pickup.translation.z
    fixture = GROUP('Test Stations')
    at_pick = shape.b((0,0,0))
    at_pick.x,at_pick.y,at_pick.z = pickup.translation.x,pickup.translation.y,base
    design_pick = shape.C.transposed() @ at_pick
    DETAIL('pickup_stand',(design_pick.x,base/2,design_pick.z),(.47,base,.38),fixture,'blue',bevel=.006)
    at_drop = shape.C.transposed() @ release.translation
    bin_root = u20(fixture)
    bin_root.location = shape.b((at_drop.x,base-BIN_FLOOR,at_drop.z))
    bin_root.rotation_euler.z = math.radians(DROP[0])
    station_root = GROUP('Bin Stand Frame',fixture)
    station_root.location = shape.b((at_drop.x,0,at_drop.z))
    station_root.rotation_euler.z = bin_root.rotation_euler.z
    DETAIL('bin_stand',(0,(base-BIN_FLOOR)/2,0),(.565,base-BIN_FLOOR,.452),station_root,'blue',bevel=.005)
    crate = u18()
    crate.rotation_mode = 'QUATERNION'
    for frame,matrix in ((1,pickup),(RELEASE_FRAME,release)):
        crate.location = matrix.translation
        crate.rotation_quaternion = matrix.to_quaternion()
        crate.keyframe_insert(data_path='location',frame=frame)
        crate.keyframe_insert(data_path='rotation_quaternion',frame=frame)
    attachment = crate.constraints.new('COPY_TRANSFORMS')
    attachment.name = 'Scripted magnetic capture'
    attachment.target = cargo_socket
    attachment.owner_space = attachment.target_space = 'WORLD'
    for frame,value in ((1,0),(PICK_FRAME,1),(RELEASE_FRAME,0)):
        attachment.influence = value
        attachment.keyframe_insert(data_path='influence',frame=frame)
    set_interpolation(crate,'CONSTANT')
    for marker in list(scene.timeline_markers):
        scene.timeline_markers.remove(marker)
    for label,frame in [('Approach',1),('Pick up',PICK_FRAME),('Lift',57),('Over U20 bin',88),
                        ('Seated',DROP_FRAME),('Release',RELEASE_FRAME),('Clear',151)]:
        scene.timeline_markers.new(label,frame=frame)
    scene.frame_set(1)
    select(controls)
    stage_view((0,.59,-.57),4.3,direction=(-.78,-1.25,3.5))
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / 'C49-pick-and-place.blend'))
    render_views(scene,[(name,frame,(.92,2.85,-4.95),(0,.65,-.66),3.18) for name,frame in
                        [('C49-carry-test',74),('C49-release-test',151)]])


if __name__ == '__main__':
    MODELS.mkdir(parents=True,exist_ok=True)
    EVIDENCE.mkdir(exist_ok=True)
    kit()
    fit_head('U29')
    fit_head('U27')
    salvage_cycle()
