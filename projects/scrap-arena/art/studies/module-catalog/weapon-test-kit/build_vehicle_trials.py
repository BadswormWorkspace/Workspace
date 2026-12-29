"""Assemble and check six editable vehicle loadout trials in Blender."""

import hashlib
import importlib.util
import json
import math
import sys
from itertools import product
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


HERE = Path(__file__).resolve().parent
ART = HERE.parents[2]
MODELS, EVIDENCE = HERE / 'models', HERE / 'evidence'


def load_script(name):
    spec = importlib.util.spec_from_file_location(name, HERE / f'{name}.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


weapons = load_script('build_weapons')
verify = load_script('verify_weapons')
kit, shape = weapons.kit, weapons.shape
DETAIL, GROUP, PORT, TUBE = weapons.DETAIL, weapons.GROUP, weapons.PORT, weapons.TUBE
b = shape.b
sys.path.insert(0, str(ART / 'shared'))
from base_pipeline import copy_matrix


def find(scene, name):
    return next(obj for obj in scene.objects if obj.name == name or obj.name.rsplit('.', 1)[0] == name)


def append_scene(path):
    with bpy.data.libraries.load(str(path)) as (source, target):
        target.scenes = source.scenes
    scene, = target.scenes
    bpy.context.window.scene = scene
    return scene


def move_to(collection, objects):
    for obj in objects:
        for old in list(obj.users_collection):
            old.objects.unlink(obj)
        collection.objects.link(obj)


def collection(scene, name):
    result = bpy.data.collections.new(name)
    scene.collection.children.link(result)
    return result


def source_collections(path, names):
    with bpy.data.libraries.load(str(path)) as (source, target):
        target.collections = [name for name in names if name in source.collections]
        assert target.collections == names, (path, target.collections)
    return dict(zip(names, target.collections))


def r03(scene):
    path = ART / 'r03/r03.blend'
    layout = json.loads((path.parent / 'r03_layout.json').read_text())
    names = [f'r03_{name}' for name in ('chassis', 'helm', 'engine', 'wheel_front', 'wheel_rear')]
    vehicle = collection(scene, 'R03 editable body and wheels')
    for name, imported in source_collections(path, names).items():
        vehicle.children.link(imported)
        for placement in layout['design']:
            if placement['type'] != name or placement['facing'] == [0, 0, -1]:
                continue
            matrix = copy_matrix(layout['types'][name]['origin'], placement)
            for obj in list(imported.objects):
                copy = obj.copy()
                copy.matrix_world = matrix @ obj.matrix_world
                vehicle.objects.link(copy)
    helm = layout['types']['r03_helm']
    top = next(Vector(port['p']) for port in helm['ports'] if port['id'] == 'top')
    return vehicle, top + Vector(helm['origin'])*layout['cell_size']


def tracked_proxy(root, long_hull):
    """Two low track loops around a tapered hull, based on the loadout board."""
    length = 3.70 if long_hull else 2.62
    profile = [(-length/2+.24,.07), (length/2-.23,.07), (length/2,.27),
               (length/2-.07,.51), (-length/2+.08,.51), (-length/2,.27)]
    for side in (-1, 1):
        x = side*.92
        verts = [(x+dx,y,z) for dx in (-.23,.23) for z,y in profile]
        faces = [(5,4,3,2,1,0),(6,7,8,9,10,11)]
        faces.extend((i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6))
        shape.mesh('track_loop', verts, faces, root, 'track')
        for i in range(int(length/.15)-2):
            z = -length/2+.19+i*.15
            DETAIL('tread_bar',(x,.516,z),(.47,.032,.105),root,'fixed',bevel=.004)
        for z in (-length/2+.29, 0, length/2-.26):
            TUBE('track_hub',(x-.24,.29,z),(x+.24,.29,z),.155,0,root,'fixed',steps=24)
        DETAIL('track_skirt',(side*.97,.53,.04),(.37,.105,length-.35),root,'armor')

    deck = .73 if long_hull else .61
    top = [(-.68,deck,-length/2+.70),(.68,deck,-length/2+.70),
           (.68,deck,length/2-.18),(-.68,deck,length/2-.18)]
    low = [(-.53,.28,-length/2+.04),(.53,.28,-length/2+.04),
           (.58,.28,length/2-.15),(-.58,.28,length/2-.15)]
    shape.mesh('wedge_hull', low+top, [(3,2,1,0),(4,5,6,7),(0,1,5,4),
               (1,2,6,5),(2,3,7,6),(3,0,4,7)], root, 'armor')
    DETAIL('front_armor',(0,.294,-length/2+.026),(.69,.16,.09),root,'fixed')
    if long_hull:
        DETAIL('rear_radiator_volume',(0,deck+.11,length/2-.54),(.71,.22,.46),root,'fixed')
        TUBE('empty_deck_ring',(0,deck,-.32),(0,deck+.11,-.32),.34,.16,root,'armor')
        DETAIL('ring_cover',(0,deck+.12,-.32),(.47,.04,.47),root,'fixed')
    return deck


def link_bar(name, start, end, width, depth, parent, finish):
    start, end = Vector(start), Vector(end)
    axis = (end - start).normalized()
    right = axis.cross(Vector((0,0,1))).normalized()
    DETAIL(name,(start+end)/2,(width,(end-start).length,depth),parent,finish,
           bevel=.018,basis=(right,axis,right.cross(axis)))


def walker_proxy(root, watcher):
    if watcher:
        DETAIL('deck',(0,.61,0),(1.40,.26,1.56),root,'armor',bevel=.065)
        for side in (-1,1):
            for z in (-.60,0,.60):
                hip, knee = (side*.61,.60,z),(side*.93,.55,z)
                foot = (side*1.14,.085,z*1.24)
                link_bar('upper_leg',hip,knee,.16,.19,root,'fixed')
                link_bar('lower_leg',knee,foot,.17,.17,root,'armor')
                DETAIL('foot',(foot[0],.055,foot[2]),(.25,.11,.25),root,'fixed')
        for x in (-.38,.38):
            DETAIL('U10_upright_envelope',(x,.98,-.37),(.11,.48,.15),root,'moving')
        DETAIL('U10_crossbar_envelope',(0,1.20,-.37),(.87,.12,.17),root,'moving')
        DETAIL('J29_U30_sensor_envelope',(0,1.36,-.37),(.35,.25,.23),root,'fixed')
        DETAIL('sensor_glass',(0,1.37,-.49),(.19,.12,.025),root,'glass')
    else:
        DETAIL('loader_chest',(0,1.54,.04),(.99,.52,.52),root,'armor',bevel=.085)
        DETAIL('loader_waist',(0,1.11,.04),(.55,.35,.37),root,'fixed')
        for x in (-.36,.36):
            link_bar('thigh',(x,1.04,.06),(x*1.13,.64,-.10),.28,.27,root,'armor')
            link_bar('shin',(x*1.13,.64,-.10),(x*1.28,.14,.12),.27,.26,root,'fixed')
            DETAIL('foot',(x*1.28,.085,-.055),(.30,.17,.49),root,'armor')
        link_bar('shovel_upper_arm',(-.42,1.62,.02),(-.73,1.14,-.33),.20,.22,root,'armor')
        link_bar('shield_arm',(.43,1.51,.02),(.76,1.21,-.31),.21,.21,root,'fixed')
        DETAIL('W37_door_envelope',(.79,1.01,-.40),(.41,.70,.11),root,'moving',bevel=.037)
        DETAIL('W37_window_envelope',(.79,1.48,-.40),(.39,.24,.084),root,'glass')


def install(code, owner, point, stem):
    host = PORT(stem+'_output',point,(0,0,-1),(0,1,0),owner)
    shape.coupling(stem,host,{'id':code+'_rear_input'},owner)
    root = weapons.BUILDERS[code]()
    root.parent = owner
    root.location = b(Vector(point)+Vector((0,0,-.04)))
    return root, bpy.context.scene.objects[host['id']]


def key_rotation(scene, owner, axis, poses):
    scene.frame_start, scene.frame_end, scene.render.fps = poses[0][0], poses[-1][0], 30
    for frame, angle, label in poses:
        owner.rotation_euler[axis] = math.radians(angle)
        owner.keyframe_insert(data_path='rotation_euler',index=axis,frame=frame,group='Trial poses')
        scene.timeline_markers.new(label,frame=frame)
    scene.frame_set(scene.frame_start)


def baked_mesh(obj, depsgraph):
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        points = np.array([tuple(evaluated.matrix_world @ vertex.co) for vertex in mesh.vertices])
        bounds = points.min(0), points.max(0)
        faces = [tuple(face.vertices) for face in mesh.polygons]
        return bounds, BVHTree.FromPolygons(points.tolist(),faces)
    finally:
        evaluated.to_mesh_clear()


def contact(left, right):
    (a_min,a_max), a_tree = left
    (b_min,b_max), b_tree = right
    return np.max(np.maximum(a_min-b_max,b_min-a_max)) <= 2e-5 and bool(a_tree.overlap(b_tree))


def audit(scene, hull, mount, root, host, probes, intended=(), *, connector=None):
    """Compare evaluated surfaces at integer frames and optional C01 limit poses."""
    scene.frame_set(scene.frame_start)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    chassis = {o.name:baked_mesh(o,depsgraph) for o in hull.all_objects if o.type=='MESH'}
    parts = [o for o in mount.children_recursive if o.type=='MESH']
    payload = {o.name for o in root.children_recursive if o.type=='MESH'}
    intended = set(intended)
    if connector is None:
        connector = scene['connector']
    rear_port = next(o for o in root.children if o.get('port'))
    contacts, seats, blocked = {}, {}, {}
    floor = (float('inf'), None)
    max_error = 0.0
    host_parts = [o for o in parts if o.name not in payload]

    def frame_check(label):
        nonlocal floor, max_error
        evaluated = {o.name:baked_mesh(o,depsgraph) for o in parts}
        max_error = max(max_error,verify.port_error(host,rear_port))
        lowest = min(float(evaluated[name][0][0][2]) for name in payload)
        if lowest < floor[0]:
            floor = lowest,label
        for part, body in product(evaluated,chassis):
            if contact(evaluated[part],chassis[body]):
                matches = seats if (part,body) in intended else contacts
                matches.setdefault((part,body),[]).append(label)
        for part, body in product(payload,host_parts):
            if part.startswith(root['module_id']+'_rear_input_wall_') and body.name.startswith(connector+'_'):
                if body.name.rsplit('.',1)[0].endswith(('_insert','_shoulder')):
                    continue
            if contact(evaluated[part],evaluated[body.name]):
                contacts.setdefault((part,body.name),[]).append(label)
        obstacles = dict(chassis,**{o.name:evaluated[o.name] for o in host_parts})
        for probe_name, origin, ray in probes:
            start = root.matrix_world @ b(origin)
            normal = (root.matrix_world.to_3x3() @ b(ray)).normalized()
            for name, (_,tree) in obstacles.items():
                if tree.ray_cast(start,normal,12)[0] is not None:
                    blocked.setdefault((probe_name,name),[]).append(label)

    frames = range(scene.frame_start,scene.frame_end+1)
    for frame in frames:
        scene.frame_set(frame)
        frame_check(frame)
    corners = 0
    if scene.get('c01_limits'):
        rig = find(scene,'C01_Controls')
        animation = rig.animation_data
        action, slot = animation.action, animation.action_slot
        animation.action = None
        for yaw, pitch in product((-135,0,135),(-10,0,25,60)):
            rig['Yaw degrees'], rig['Pitch degrees'] = float(yaw), float(pitch)
            rig.update_tag()
            bpy.context.view_layer.update()
            frame_check(f'{yaw}° yaw, {pitch}° pitch')
            corners += 1
        animation.action = action
        animation.action_slot = slot
    scene.frame_set(scene.frame_start)
    return {'vehicle':scene['vehicle'], 'module':root['module_id'], 'body_basis':scene['body_basis'],
            'range':[frames.start,frames.stop-1], 'frames':len(frames), 'limit_poses':corners,
            'chassis_meshes':len(chassis), 'mount_and_payload_meshes':len(parts),
            'max_port_error_m':max_error, 'payload_min_z_m':floor[0], 'min_z_pose':floor[1],
            'surface_contacts':[{'parts':pair,'samples':poses} for pair,poses in sorted(contacts.items())],
            'intentional_seats':[{'parts':pair,'samples':len(poses)} for pair,poses in sorted(seats.items())],
            'modeled_path_obstructions':[{'probe':probe,'part':part,'samples':poses}
                                         for (probe,part),poses in sorted(blocked.items())]}


def trial(vehicle, code, body_basis, fixture=None):
    scene = append_scene(MODELS / fixture) if fixture else bpy.data.scenes.new(f'{vehicle} {code}')
    bpy.context.window.scene = scene
    scene.name = f'{vehicle} · {code}' + (' · proxy' if 'proxy' in body_basis else '')
    scene['vehicle'],scene['body_basis'] = vehicle,body_basis
    scene.unit_settings.system = 'METRIC'
    scene.frame_start = 1
    if not fixture:
        scene.frame_end = 1
    weapons.materials()
    for name, color in {'armor':(.42,.34,.235), 'track':(.105,.114,.12)}.items():
        shape.MATERIALS[name] = bpy.data.materials.get(name) or shape.material(name,color)
    scene.frame_set(1)
    return scene


def scout_closeup(scene, root, code):
    scene.frame_set(31)
    target = root.matrix_world @ b((0,-.16,-.15))
    eye = target + root.matrix_world.to_3x3() @ b((.90,.85,-2.1))
    scene.frame_set(1)
    to_design = shape.C.transposed()
    return f'V01-{code}-mount',31,tuple(to_design @ eye),tuple(to_design @ target),1.72


def scout(code):
    fixture = 'C01-W01-test.blend'
    scene = trial('V01 Scout',code,'Editable R03 shell and wheels with proposed roof adapter',fixture)
    hull, point = r03(scene)
    mount = find(scene,'C01')
    # Keep the verified C01 deck, including its keyed connection, as the upper half of the adapter.
    # Two narrow feet seat on the roof plate beside its raised ring and bolts.
    deck = GROUP('Proposed R03 roof adapter',mount)
    feet = [DETAIL('Roof adapter foot',(x,-.018,0),(.016,.036,.22),deck,'fixed')
            for x in (-.155,.155)]
    DETAIL('Roof adapter bridge',(0,-.006,0),(.326,.012,.22),deck,'fixed')
    mount.location = b((point[0],point[1]+.052,point[2]))
    host = find(scene,'elbow_to_W01_out')
    root = find(scene,'W01_rear_input').parent
    scene['connector'] = 'elbow_to_W01'
    scene['c01_limits'] = True
    probes = []
    if code == 'W25':
        for obj in [*root.children_recursive,root]:
            bpy.data.objects.remove(obj,do_unlink=True)
        root = weapons.w25()
        root.parent = host.parent
        root.location = host.location + b((0,0,-.04))
        probes = [('W25 optic center',(0,0,-.486),(0,0,-1))]
    roof_plate = find(scene,'r03_helm.port_top_plate')
    result = audit(scene,hull,mount,root,host,probes,
                   intended=[(foot.name,roof_plate.name) for foot in feet])
    shots = [scout_closeup(scene,root,code),
             (f'V01-{code}',1,(4.8,4.0,-6.8),(0,1.29,.19),6.48)]
    return scene,result,shots


def disc_runner():
    scene = trial('V03 Disc Runner','W04','T01 low wedge and U01 armor proxy from revision 3','C04-W04-test.blend')
    vehicle = GROUP('T01 wedge chassis proxy')
    deck = tracked_proxy(vehicle,False)
    hull = collection(scene,'T01 and U01 chassis proxy')
    move_to(hull,[vehicle,*vehicle.children_recursive])
    mount = find(scene,'C04')
    # The guide foot overhangs the left deck edge. Bridge it onto the hull.
    outrigger = DETAIL('Proposed left deck outrigger',(-.79,-.031,0),(.62,.060,.59),mount,'fixed')
    mount.location = b((0,deck+.061,-.19))
    scene['connector'] = 'A00_bracket_payload'
    host = find(scene,'J03_output')
    root = find(scene,'W04_rear_input').parent
    result = audit(scene,hull,mount,root,host,[],intended=[(outrigger.name,find(scene,'wedge_hull').name)])
    shots = [('V03-W04-offset',31,(-2.35,2.65,-3.0),(0,1.02,-.31),3.7),
             ('V03-W04',1,(3.0,2.6,-4.8),(0,.75,-.10),3.78)]
    return scene,result,shots


def watcher():
    scene = trial('V06 Watcher','W17','M10 six-leg body and U10/J29/U30 envelope proxy from revision 3')
    vehicle = GROUP('M10 and portal envelope proxy')
    walker_proxy(vehicle,True)
    hull = collection(scene,'M10 chassis and sensor portal proxy')
    move_to(hull,[vehicle,*vehicle.children_recursive])
    mount = GROUP('J09 proposed rear plinth')
    mount.location = b((.62,.74,.50))
    DETAIL('Rear deck edge pad',(-.032,.024,0),(.35,.046,.34),mount,'armor')
    TUBE('yaw_plinth',(0,.046,0),(0,.132,0),.18,0,mount,'fixed')
    yaw = GROUP('J09 yaw trial',mount)
    TUBE('yaw_table',(0,.134,0),(0,.196,0),.153,0,yaw,'moving')
    DETAIL('pod support',(0,.27,.078),(.22,.15,.15),yaw,'fixed')
    scene['connector'] = 'Watcher_A00'
    root, host = install('W17',yaw,(0,.35,0),scene['connector'])
    key_rotation(scene,yaw,2,[(1,0,'Forward'),(19,-30,'Left limit'),(37,30,'Right limit'),(55,0,'Forward')])
    probes = [(f'cell {column+1},{row+1}',(x,y,-.445),(0,0,-1))
              for column,x in enumerate((-.110,0,.110)) for row,y in enumerate((-.104,0,.104))]
    result = audit(scene,hull,mount,root,host,probes)
    angles = {}
    for frame in sorted({frame for hit in result['modeled_path_obstructions'] for frame in hit['samples']}):
        scene.frame_set(frame)
        angles[frame] = round(math.degrees(yaw.rotation_euler.z),2)
    result['obstructed_yaw_by_frame_deg'] = angles
    result['catalog_face_cells'],result['reference_face_openings'] = 9,6
    shots = [('V06-W17-face',1,(1.20,1.33,-1.7),(.62,1.09,.24),.72),
             ('V06-W17',1,(3.0,2.9,-4.5),(0,.69,-.02),3.45)]
    return scene,result,shots


def breacher():
    scene = trial('V05 Breacher','W32','M06 loader, shoulder and W37 shield envelope proxy from revision 3')
    vehicle = GROUP('M06 loader and shield envelope proxy')
    walker_proxy(vehicle,False)
    hull = collection(scene,'M06 body and W37 shield proxy')
    move_to(hull,[vehicle,*vehicle.children_recursive])
    mount = GROUP('J16 proposed shovel elbow')
    mount.location = b((-.82,1.14,-.33))
    hinge = TUBE('shoulder hinge',(.10,0,0),(.165,0,0),.12,0,mount,'fixed')
    pitch = GROUP('J16 shovel pitch trial',mount)
    link_bar('shovel forearm',(0,0,.025),(0,0,-.27),.15,.16,pitch,'moving')
    scene['connector'] = 'Breacher_A00'
    root, host = install('W32',pitch,(0,0,-.30),scene['connector'])
    key_rotation(scene,pitch,0,[(1,-16,'Carry'),(25,18,'Raised'),(55,-53,'Low sweep'),(79,-16,'Carry')])
    result = audit(scene,hull,mount,root,host,[],
                   intended=[(hinge.name,find(scene,'shovel_upper_arm').name)])
    shots = [('V05-W32-low',55,(-3.1,2.2,-4.2),(0,.91,-.20),2.75),
             ('V05-W32',1,(-3.1,2.35,-4.2),(0,.92,-.13),2.78)]
    return scene,result,shots


def mortar():
    scene = trial('V04 Recoil Battery alternate','W05','T05 long tracked hull and rear radiator proxy from revision 3')
    vehicle = GROUP('T05 long hull proxy')
    deck = tracked_proxy(vehicle,True)
    hull = collection(scene,'T05 chassis proxy')
    move_to(hull,[vehicle,*vehicle.children_recursive])
    mount = GROUP('Fixed mortar deck adapter proposal')
    mount.location = b((0,deck+.146,-.32))
    DETAIL('Fixed mortar pedestal',(0,.13,.06),(.21,.25,.13),mount,'fixed')
    scene['connector'] = 'Mortar_A00'
    root, host = install('W05',mount,(0,.25,0),scene['connector'])
    lift = Vector((0,.889,-.458)).normalized()
    depth = Vector((0,-lift.z,lift.y))
    exits = [Vector((x,.075,-.278))+depth*z+lift*.17 for x,z in product((-.074,.074),(-.071,.071))]
    probes = [(f'cell {i+1}',tuple(p),tuple(lift)) for i,p in enumerate(exits)]
    result = audit(scene,hull,mount,root,host,probes)
    shots = [('V04-W05-cells',1,(1.15,2.5,-1.91),(0,1.12,-.57),.88),
             ('V04-W05',1,(3.3,3.0,-4.7),(0,.60,0),4.34)]
    return scene,result,shots


def main():
    baseline = [
        verify.installed_audit('C01-W01-test.blend','W01','elbow_to_W01_out','elbow_to_W01',verify.c04_poses),
        verify.installed_audit('C04-W04-test.blend','W04','J03_output','A00_bracket_payload',verify.c04_poses),
    ]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    default_scene = bpy.context.scene
    report, scenes = [], []
    weapons.kit.EVIDENCE = EVIDENCE
    for build in (lambda:scout('W01'),disc_runner,watcher,breacher,mortar,lambda:scout('W25')):
        scene, result, shots = build()
        print(f"TRIAL {scene.name}: {result['frames']} frames, {result['limit_poses']} limit poses, "
              f"{len(result['surface_contacts'])} contact pairs, "
              f"{len(result['modeled_path_obstructions'])} obstructed path/part pairs",flush=True)
        assert result['max_port_error_m'] < 2e-5, result
        kit.render_views(scene,shots)
        scene.frame_set(1)
        scene.render.filepath = '//'
        if not scene.timeline_markers:
            scene.timeline_markers.new('Installed trial',frame=1)
        report.append(result)
        scenes.append((scene,shots[-1]))
    intro = bpy.data.texts.new('START HERE - Vehicle weapon trials')
    intro.write('SCRAP ARENA VEHICLE WEAPON TRIALS\n\n'
                'Select a loadout in the scene menu and scrub its marked timeline.\n'
                'Numpad 0 switches between the per-scene review camera and the orbit view.\n'
                'V01 uses the editable R03 model and a proposed roof adapter.\n'
                'V03–V06 use named chassis proxies derived from revision 3.\n'
                'W05 on V04 is a fixed alternate payload. W25 is a V01 swap.\n'
                'C01 and C04 retain their original mount animation.\n'
                'See the verification JSON for sampled contacts and straight path probes.\n')
    bpy.context.window.scene, (_,_,eye,target,width) = scenes[0]
    kit.stage_view(target,width*1.25,direction=tuple(Vector(eye)-Vector(target)))
    bpy.ops.object.select_all(action='DESELECT')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                area.spaces.active.region_3d.view_perspective = 'CAMERA'
    bpy.data.scenes.remove(default_scene)
    path = MODELS / 'Vehicle_Weapon_Trials.blend'
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True)
    report_path = MODELS / 'vehicle-trial-verification.json'
    report_path.write_text(json.dumps({
        'file':path.name, 'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
        'scope':'Sampled evaluated mesh surface overlap and straight visual path probes. '
                'Static chassis, no containment or between-frame guarantees, and no engine validation.',
        'fixture_baselines':baseline, 'trials':report},indent=2)+'\n',encoding='utf-8')


if __name__ == '__main__':
    main()
