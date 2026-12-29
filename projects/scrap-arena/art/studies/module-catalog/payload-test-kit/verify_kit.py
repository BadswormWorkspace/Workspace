"""Check utility exports, interchangeable C01 payloads and the C49 pickup cycle."""

import hashlib
import importlib.util
import json
from itertools import product
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
spec = importlib.util.spec_from_file_location('checks', HERE.parent / 'vehicle-assembly-blockouts/verify_assemblies.py')
checks = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checks)
EPS = 2e-5
PICK, SEATED, RELEASE = 26,116,123


def sha(name):
    return hashlib.sha256((MODELS / name).read_bytes()).hexdigest()


def descendants(body):
    return {obj.name for obj in bpy.data.objects[body].children_recursive if obj.type=='MESH'}


def touches(meshes, pairs):
    bounds = {name:(v.min(0),v.max(0)) for name,(v,_) in meshes.items()}
    trees = {}
    for left,right in pairs:
        lo_a,hi_a = bounds[left]
        lo_b,hi_b = bounds[right]
        if np.max(np.maximum(lo_a-hi_b,lo_b-hi_a)) > EPS:
            continue
        for name in (left,right):
            if name not in trees:
                vertices,faces = meshes[name]
                trees[name] = BVHTree.FromPolygons(vertices.tolist(),faces)
        if trees[left].overlap(trees[right]):
            yield left,right


def audit_head(module):
    file = f'C01-{module}-test.blend'
    bpy.ops.wm.open_mainfile(filepath=str(MODELS / file))
    scene = bpy.context.scene
    scene.frame_set(1)
    rig = bpy.data.objects['C01_Controls']
    rig.animation_data_clear()
    host = bpy.data.objects['elbow_to_W01_out']
    port = bpy.data.objects[module+'_rear_input']
    head = port.parent
    pitch = bpy.data.objects['J16_pitch']
    assert head.parent == pitch
    own = descendants(head.name)
    others = set(checks.geometry()) - own
    pairs = [(left,right) for left,right in product(sorted(own),sorted(others))
             if not (left.startswith(module+'_rear_input_wall_') and right.startswith('elbow_to_W01_'))]
    measurements = []
    hits = []
    for yaw,p in product((-135,0,135),(-10,0,25,60)):
        rig['Yaw degrees'],rig['Pitch degrees'] = float(yaw),float(p)
        rig.update_tag()
        bpy.context.view_layer.update()
        host_n = checks.direction(pitch,(0,0,-1))
        guest_n = checks.direction(head,(0,0,1))
        displacement = checks.origin(port)-checks.origin(host)
        measurements.append(max((displacement-host_n*.04).length,(host_n+guest_n).length))
        hits.extend({'pose':[yaw,p],'parts':pair} for pair in touches(checks.geometry(),pairs))
    assert max(measurements) < EPS,(head.name,max(measurements))
    return {'module':module,'file':file,'sha256':sha(file),'combined_sample_poses':len(measurements),
            'attachment_error_m':max(measurements),'tested_pairs_per_pose':len(pairs),'unexpected_contacts':hits}


def check_cycle():
    file = 'C49-pick-and-place.blend'
    bpy.ops.wm.open_mainfile(filepath=str(MODELS / file))
    scene = bpy.context.scene
    crate = bpy.data.objects['U18_Salvage_Crate']
    attachment = crate.constraints['Scripted magnetic capture']
    cargo = sorted(descendants(crate.name))
    stations = sorted(descendants('Test Stations'))
    moving = sorted(descendants('J09_yaw'))
    fixed_rig = sorted(set(descendants('C49'))-set(moving))
    endpoints = set(cargo) | set(stations)
    moving_pairs = [*product(cargo,moving), *product(cargo,fixed_rig),
                    *product(cargo,stations), *product(moving,stations)]
    seen = []
    hits = []
    supported = {'pickup':[], 'bin':[]}
    lift = 0.0
    max_attach_error = 0.0
    contacts = {('crate_bottom','pickup_stand'),('crate_bottom','bin_interior_floor'),
                ('crate_pickup_plate','magnet_working_face')}
    for frame in range(1,152):
        scene.frame_set(frame)
        assert abs(attachment.influence - (1 if PICK<=frame<RELEASE else 0)) < EPS, frame
        meshes = checks.geometry()
        crate_origin = checks.origin(crate)
        seen.append(tuple(crate_origin))
        lift = max(lift, float(crate_origin.y-seen[0][1]))
        if PICK <= frame < RELEASE:
            max_attach_error = max(max_attach_error,(crate_origin-checks.origin(attachment.target)).length)
        bottom = meshes['crate_bottom'][0][:,2].min()
        crate_top = meshes['crate_pickup_plate'][0][:,2].max()
        magnet_bottom = meshes['magnet_working_face'][0][:,2].min()
        pickup_top = meshes['pickup_stand'][0][:,2].max()
        bin_top = meshes['bin_interior_floor'][0][:,2].max()
        assert bottom >= max(pickup_top,bin_top)-EPS, (frame,bottom,pickup_top,bin_top)
        if frame <= PICK:
            supported['pickup'].append(abs(bottom-pickup_top))
        if SEATED <= frame:
            supported['bin'].append(abs(bottom-bin_top))
        if PICK <= frame < RELEASE:
            assert abs(crate_top-magnet_bottom) < EPS, (frame,crate_top,magnet_bottom)
        for a,b in touches(meshes,moving_pairs):
            if (a,b) not in contacts:
                hits.append({'frame':frame,'parts':[a,b]})
    drift_before = max(np.linalg.norm(np.array(p)-seen[0]) for p in seen[:PICK])
    drift_after = max(np.linalg.norm(np.array(p)-seen[-1]) for p in seen[RELEASE-1:])
    relocation = float(np.linalg.norm(np.array(seen[-1])-seen[0]))
    assert max(drift_before,drift_after,max_attach_error,*[max(errors) for errors in supported.values()]) < EPS
    assert lift > .35 and relocation > 1.0,(lift,relocation)
    return {'file':file,'sha256':sha(file),'timeline_frames_checked':len(seen),'fixtures_and_cargo':len(endpoints),
            'checked_mesh_pairs_per_frame':len(moving_pairs),'pickup_frame':PICK,'seated_frame':SEATED,
            'release_frame':RELEASE,'lift_m':lift,'relocation_m':relocation,'attached_pose_error_m':max_attach_error,
            'unexpected_contacts':hits,'intended_contacts':[list(pair) for pair in sorted(contacts)]}


def imports():
    records = {}
    for name in ('U18','U20','U27','U29'):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(MODELS / f'{name}.glb'))
        root = next(obj for obj in bpy.context.scene.objects if obj.get('module_id')==name)
        assert root.matrix_world.translation.length < EPS
        if name in ('U27','U29'):
            port = bpy.data.objects[name+'_rear_input']
            assert port.parent == root and port.location.length < EPS
        records[name] = {'mesh_count':len(descendants(root.name)),'sha256':sha(name+'.glb')}
    return records


if __name__ == '__main__':
    heads = [audit_head(name) for name in ('U29','U27')]
    cycle = check_cycle()
    result = {'kit_sha256':sha('Utility_Test_Kit.blend'),'individual_reimports':imports(),
              'mount_tests':heads,'pick_and_place':cycle,
              'scope':'kinematic demonstrations on local fixtures; no loads, continuous clearance or engine integration'}
    (MODELS / 'kit-verification.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps({**result,'pick_and_place':{**cycle,'unexpected_contacts':cycle['unexpected_contacts'][:8]},
                      'cycle_contact_count':len(cycle['unexpected_contacts'])}))
    assert not cycle['unexpected_contacts'] and all(not row['unexpected_contacts'] for row in heads)
