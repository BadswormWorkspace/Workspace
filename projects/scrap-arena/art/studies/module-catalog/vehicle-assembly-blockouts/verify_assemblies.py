"""Verify motion, occupied ports and neutral exports of the two Blender scenes."""

import hashlib
import json
import math
from itertools import combinations, product
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
TOL = 1e-5
TIMELINE_TOL = 1e-4
TO_BLENDER = Matrix(((1,0,0),(0,0,-1),(0,1,0)))
TO_DESIGN = TO_BLENDER.transposed()


def get(name):
    return bpy.data.objects[name]


def origin(body):
    return TO_DESIGN @ body.matrix_world.translation


def direction(body, axis):
    return TO_DESIGN @ (body.matrix_world.to_3x3() @ (TO_BLENDER @ Vector(axis)))


def state_groups(config):
    candidates = {'yaw':config['yaw_body'], 'pitch':config['pitch_body']}
    if 'slide_body' in config:
        candidates.update(slide=config['slide_body'], pendant=config['payload'])
    motion_bodies = {name:kind for kind,name in candidates.items()}
    groups = {}
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH':
            continue
        parent = obj.parent
        while parent and parent.name not in motion_bodies:
            parent = parent.parent
        groups[obj.name] = motion_bodies[parent.name] if parent else 'fixed'
    return groups


def geometry():
    result = {}
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for obj in bpy.context.scene.objects:
        if obj.type == 'MESH':
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            points = np.array([tuple(evaluated.matrix_world @ v.co) for v in mesh.vertices])
            faces = [tuple(face.vertices) for face in mesh.polygons]
            result[obj.name] = (points,faces)
            evaluated.to_mesh_clear()
    return result


def pose_error(config, values):
    y, p, *extend = values
    yaw, pitch = get(config['yaw_body']), get(config['pitch_body'])
    ry, rp = Matrix.Rotation(math.radians(y),3,'Y'), Matrix.Rotation(math.radians(p),3,'X')
    yaw_center = Vector(config['yaw_center_m'])
    pitch_center = yaw_center + ry @ Vector(config['pitch_center_yaw_local_m'])
    errors = [(origin(yaw)-yaw_center).length, (origin(pitch)-pitch_center).length,
              (direction(yaw,(0,0,-1)) - ry @ Vector((0,0,-1))).length,
              (direction(pitch,(0,0,-1)) - ry @ rp @ Vector((0,0,-1))).length]
    payload = get(config['payload'])
    if extend:
        slide = get(config['slide_body'])
        stage_origin = pitch_center + ry @ rp @ Vector((0,0,-extend[0]))
        pendant_origin = stage_origin + ry @ rp @ Vector(config['magnet_pivot_slide_local_m'])
        errors.extend(((origin(slide)-stage_origin).length, (origin(payload)-pendant_origin).length,
                       (direction(payload,(0,-1,0))-Vector((0,-1,0))).length))
    else:
        errors.append((direction(payload,(0,0,-1)) - ry @ rp @ Vector((0,0,-1))).length)
    return max(errors)


def port_error(config):
    ports = {port['id']:port for port in config['ports']}
    errors = []
    for pair in config['couplings']:
        host, guest = (ports[pair[key]] for key in ('host','guest'))
        host_n = direction(get(host['owner']),host['normal'])
        guest_n = direction(get(guest['owner']),guest['normal'])
        actual = origin(get(guest['id'])) - origin(get(host['id']))
        errors += [(actual-host_n*pair['gap_m']).length, (host_n+guest_n).length]
    return max(errors)


def sampled_clearance(meshes, groups, pairs, pose):
    bounds = {name:(vertices.min(axis=0),vertices.max(axis=0)) for name,(vertices,_) in meshes.items()}
    collisions = []
    trees = {}
    for a,b in pairs:
        a_lo,a_hi = bounds[a]
        b_lo,b_hi = bounds[b]
        if max(np.maximum(a_lo-b_hi,b_lo-a_hi)) > TOL:
            continue
        for name in (a,b):
            if name not in trees:
                vertices,faces = meshes[name]
                trees[name] = BVHTree.FromPolygons(vertices.tolist(),faces)
        if trees[a].overlap(trees[b]):
            collisions.append({'pose':pose,'parts':[a,b],'groups':[groups[a],groups[b]]})
    moving_floor = min(lo[2] for name,(lo,_) in bounds.items() if groups[name] != 'fixed')
    return collisions, float(moving_floor - bounds['fixture_plate'][1][2])


def fits(requires_pendant):
    """Use faceted bore inradii for the modeled concentric radial fits."""
    pairs = [('pitch_pin','pitch_bearing_left'),('pitch_pin','pitch_bearing_right')]
    if requires_pendant:
        pairs += [('pendant_pin','tip_hanger_ear_left'),('pendant_pin','tip_hanger_ear_right'),
                  ('pedestal_rotor','pedestal_bearing')]
    else:
        pairs.append(('J08_rotor_core','J08_stationary_base'))
    result = {}
    for pin_name,bore_name in pairs:
        shaft,bore = get(pin_name),get(bore_name)
        gap = bore['inner_radius'] * math.cos(math.pi/(len(bore.data.vertices)//4)) - shaft['outer_radius']
        assert gap > 0, (pin_name,bore_name,gap)
        result[f'{pin_name}/{bore_name}'] = gap
    return result


def verify_export(asset, reference, config):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / f'{asset}.glb'))
    exported = geometry()
    assert exported.keys() == reference.keys()
    assert get(config['pitch_body']).parent.name == config['yaw_body']
    if 'slide_body' in config:
        assert get(config['slide_body']).parent.name == config['pitch_body']
        assert get(config['payload']).parent.name == config['slide_body']
    else:
        assert get(config['payload']).parent.name == config['pitch_body']
    result = 0.0
    for name in reference:
        a,b = reference[name][0],exported[name][0]
        d = np.linalg.norm(a[:,None,:]-b[None,:,:],axis=2)
        result = max(result, float(d.min(axis=0).max()), float(d.min(axis=1).max()))
    return result


def inspect(asset):
    manifest_path = MODELS / f'{asset}.json'
    source_path = MODELS / f'{asset}.blend'
    config = json.loads(manifest_path.read_text())
    bpy.ops.wm.open_mainfile(filepath=str(source_path))
    scene = bpy.context.scene
    control = get(asset+'_Controls')
    channels = ['Yaw degrees','Pitch degrees'] + (['Extension m'] if 'slide_body' in config else [])
    scene.frame_set(1)
    neutral = geometry()
    groups = state_groups(config)
    radial = fits('slide_body' in config)
    # The concentric fits use their own radial geometry. Check all remaining
    # cross-body pairs against the actual evaluated mesh surfaces.
    bearing_pairs = {frozenset(pair.split('/')) for pair in radial}
    pairs = [(a,b) for a,b in combinations(groups,2) if groups[a]!=groups[b] and frozenset((a,b)) not in bearing_pairs]
    timeline_error = 0.0
    mate_error = 0.0
    for frame in range(scene.frame_start,scene.frame_end+1):
        scene.frame_set(frame)
        values = [float(control[key]) for key in channels]
        for key,value in zip(channels,values):
            low,high = config['limits'][key]
            assert low-TOL <= value <= high+TOL, (asset,frame,key,value)
        timeline_error = max(timeline_error,pose_error(config,values))
        mate_error = max(mate_error,port_error(config))
    control.animation_data_clear()
    angles = []
    for key in channels:
        low,high = config['limits'][key]
        angles.append(sorted({low,high,(low+high)/2,0}))
    poses = list(product(*angles))
    hits = []
    deck_gap = math.inf
    drive_error = 0.0
    for pose in poses:
        for key,value in zip(channels,pose):
            control[key] = float(value)
        control.update_tag()
        bpy.context.view_layer.update()
        drive_error = max(drive_error,pose_error(config,pose))
        mate_error = max(mate_error,port_error(config))
        collisions,gap = sampled_clearance(geometry(),groups,pairs,pose)
        hits.extend(collisions)
        deck_gap = min(deck_gap,gap)
    guide = None
    if 'guide' in config:
        g = config['guide']
        a,b = g['axial_interval_m']
        c,d = g['slider_interval_retracted_m']
        stroke = config['limits']['Extension m'][1]
        engagement = min(min(b,d+s)-max(a,c+s) for s in (0,stroke))
        side_gap = (g['clear_opening_m']-g['stage_width_m'])/2
        assert engagement > 0 and side_gap > 0
        guide = {'stroke_m':stroke,'minimum_overlap_m':engagement,'nominal_gap_per_side_m':side_gap,
                 'pendant':'Downward face held by prescribed inverse elevation'}
    glb_error = verify_export(asset,neutral,config)
    assert max(drive_error,mate_error,glb_error) < TOL, (asset,drive_error,mate_error,glb_error)
    assert timeline_error < TIMELINE_TOL, (asset,timeline_error)
    if deck_gap <= 0:
        raise RuntimeError(f'{asset} moving geometry reaches the deck plane')
    result = {
        'id':asset, 'result':'pass' if not hits else 'sampled intersections',
        'source_sha256':hashlib.sha256(source_path.read_bytes()).hexdigest(),
        'glb_sha256':hashlib.sha256((MODELS / f'{asset}.glb').read_bytes()).hexdigest(),
        'timeline_frames':151, 'combined_sample_poses':len(poses), 'cross_body_mesh_pairs':len(pairs),
        'sampled_intersections':hits, 'minimum_sampled_height_above_fixture_m':deck_gap,
        'modeled_radial_gaps_m':radial, 'guide':guide,
        'max_pose_error':drive_error,'max_timeline_pose_error':timeline_error,
        'max_mating_error':mate_error,'max_neutral_glb_error_m':glb_error,
        'scope':'sampled surface intersections and kinematic transforms; no continuous collision, dynamics, retention or installed vehicle check',
    }
    (MODELS / f'{asset}-verification.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps({**result,'sampled_intersections':hits[:8],'intersection_count':len(hits)}))
    return not hits


if __name__ == '__main__':
    results = [inspect(asset) for asset in ('C01','C49')]
    assert all(results), 'See verification files for sampled intersections'
