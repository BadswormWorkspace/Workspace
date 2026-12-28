"""Check saved C50 geometry, combined travel and camera visibility in Blender."""

import hashlib
import json
import math
from itertools import product
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
STEP_DEG = 2
PADDING_M = 2e-6
OPTICAL_DEPTH_M = 3.0
FITS = (('yaw_shaft', 'yaw_bearing'), ('pitch_pin_left', 'pitch_bearing_left'),
        ('pitch_pin_right', 'pitch_bearing_right'))


def design(vectors):
    values = np.array([tuple(v) for v in vectors], dtype=float)
    return values[..., [0, 2, 1]] * (1, 1, -1)


def rotation(axis, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    if axis == 'yaw':
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def corners(low, high):
    return np.array(list(product(*zip(low, high))))


def group(obj):
    ancestors = []
    for parent in iter_parents(obj):
        ancestors.append(parent.name)
    if 'J29_pitch' in ancestors:
        return 'pitch'
    if 'J29_yaw' in ancestors:
        return 'yaw'
    assert 'C50_fixed' in ancestors, obj.name
    return 'fixed'


def iter_parents(obj):
    while obj.parent:
        obj = obj.parent
        yield obj


def geometry():
    return {obj.name: design(obj.matrix_world @ vertex.co for vertex in obj.data.vertices)
            for obj in bpy.context.scene.objects if obj.type == 'MESH'}


def fits_from_geometry(meshes):
    result = {}
    for shaft, bearing in FITS:
        socket = bpy.data.objects[bearing]
        a, b = design([socket.matrix_world @ Vector((p[0], -p[2], p[1]))
                       for p in (socket['tube_start'], socket['tube_end'])])
        direction = (b-a) / np.linalg.norm(b-a)

        def radial(points):
            offset = points - a
            return np.linalg.norm(offset - np.outer(offset @ direction, direction), axis=1)

        shaft_radius = radial(meshes[shaft]).max()
        bore_radii = radial(meshes[bearing])
        bore = bore_radii.min()
        # The builder makes two 32-sided inner rings. Measure their radii from
        # the saved vertices and use the polygon inradius for worst orientation.
        assert len(meshes[bearing]) == 128 and np.count_nonzero(bore_radii < bore + PADDING_M) == 64
        gap = float(bore * math.cos(math.pi/32) - shaft_radius - PADDING_M)
        assert gap > 0, (shaft, bearing, gap)
        result[f'{shaft}/{bearing}'] = gap
    return result


def transformed(points, body, yaw, pitch, yaw_center, pivot):
    if body == 'fixed':
        return points
    if body == 'pitch':
        points = pivot + (points - pivot) @ pitch.T
    return yaw_center + (points - yaw_center) @ yaw.T


def motion_padding(points, body, yaw_center, pivot, use_yaw, use_pitch):
    pad = np.zeros(3)
    half_step = math.radians(STEP_DEG / 2)
    if use_yaw and body in ('yaw', 'pitch'):
        # Rigid yaw has zero vertical displacement. The triangle bound covers
        # all concurrent pitches when the points also belong to the cradle.
        if body == 'pitch':
            radius = np.linalg.norm(pivot-yaw_center) + np.linalg.norm(points-pivot, axis=1).max()
        else:
            radius = np.linalg.norm((points-yaw_center)[:, [0, 2]], axis=1).max()
        pad[[0, 2]] += half_step * radius
    if use_pitch and body == 'pitch':
        radius = np.linalg.norm((points-pivot)[:, 1:], axis=1).max()
        pad[0 if use_yaw else 1:] += half_step * radius
    return pad


def clearance(meshes, bodies, yaw_grid, pitch_grid, yaw_center, pivot):
    results = []
    fits = {frozenset(pair) for pair in FITS}
    for group_a, group_b in [('fixed', 'yaw'), ('fixed', 'pitch'), ('yaw', 'pitch')]:
        use_yaw, use_pitch = group_a == 'fixed', group_b == 'pitch'
        angles = list(product(yaw_grid if use_yaw else [0], pitch_grid if use_pitch else [0]))
        yaw_mats = np.array([rotation('yaw', yaw) for yaw, _ in angles])
        pitch_mats = np.array([rotation('pitch', pitch) for _, pitch in angles])
        bounds = {}
        for name, points in meshes.items():
            body = bodies[name]
            if body not in (group_a, group_b):
                continue
            # Column-vector transforms, batched over the combined poses.
            pose = np.broadcast_to(points, (len(angles), *points.shape))
            if body == 'pitch':
                pose = pivot + (pose-pivot) @ pitch_mats.transpose(0, 2, 1)
            if body in ('yaw', 'pitch'):
                pose = yaw_center + (pose-yaw_center) @ yaw_mats.transpose(0, 2, 1)
            pad = motion_padding(points, body, yaw_center, pivot, use_yaw, use_pitch)
            bounds[name] = (pose.min(axis=1)-pad, pose.max(axis=1)+pad)
        for a, b in product((n for n in bounds if bodies[n] == group_a), (n for n in bounds if bodies[n] == group_b)):
            if frozenset((a, b)) in fits:
                continue
            (alo, ahi), (blo, bhi) = bounds[a], bounds[b]
            separating = np.maximum(blo-ahi, alo-bhi).max(axis=1) - PADDING_M
            worst = int(separating.argmin())
            results.append({'parts': [a, b], 'axes_deg': [int(v) for v in angles[worst]],
                            'lower_bound_m': float(separating[worst])})
    return sorted(results, key=lambda row: row['lower_bound_m'])


def check_optics(meshes, bodies, yaw_grid, pitch_grid, yaw_center, pivot, lens, fov):
    slope_x, slope_y = np.tan(np.radians(np.array(fov)/2))
    normals = np.array([[1, 0, slope_x], [-1, 0, slope_x], [0, 1, slope_y],
                        [0, -1, slope_y], [0, 0, 1], [0, 0, -1]], dtype=float)
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    offsets = np.array([0, 0, 0, 0, 0, OPTICAL_DEPTH_M])
    angles = list(product(yaw_grid, pitch_grid))
    yaw_mats = np.array([rotation('yaw', y) for y, _ in angles])
    pitch_mats = np.array([rotation('pitch', p) for _, p in angles])
    lower_bound = np.full(len(angles), math.inf)
    for name, points in meshes.items():
        body = bodies[name]
        if body == 'pitch':
            # The entire pitch group is behind the modeled optical origin.
            assert (points[:, 2] - pivot[2]).min() > lens[2] + PADDING_M, name
            continue
        box = corners(points.min(axis=0), points.max(axis=0))
        pad = math.radians(STEP_DEG / 2) * np.linalg.norm(box-pivot, axis=1).max()
        if body == 'fixed':
            yaw_radius = np.linalg.norm((box-yaw_center)[:, [0, 2]], axis=1).max()
            pitch_radius = (np.linalg.norm(box-yaw_center, axis=1).max() + np.linalg.norm(pivot-yaw_center))
            pad = math.radians(STEP_DEG / 2) * (yaw_radius + pitch_radius)
            local = ((box-yaw_center) @ yaw_mats - (pivot-yaw_center)) @ pitch_mats - lens
        else:
            local = (box-pivot) @ pitch_mats - lens
        outside = (local @ normals.T - offsets).min(axis=1).max(axis=1)
        lower_bound = np.minimum(lower_bound, outside - pad - PADDING_M)
    grid = lower_bound.reshape(len(yaw_grid), len(pitch_grid))
    # A pitch row is certified only if every yaw interval separates.
    by_pitch = grid.min(axis=0)
    safe = [int(pitch_grid[i]) for i in range(len(pitch_grid)) if np.all(by_pitch[i:] > 0)]
    witnesses = optical_witnesses(meshes, bodies, yaw_center, pivot, lens, slope_x, slope_y)
    return {'frustum_depth_m': OPTICAL_DEPTH_M, 'combined_cells_certified': int(np.count_nonzero(grid > 0)),
            'combined_cells_total': len(angles), 'full_yaw_clear_pitch_from_deg': safe[0] if safe else None,
            'per_pitch_worst_face_separation_m': [[int(p), float(g)] for p, g in zip(pitch_grid, by_pitch)],
            'occlusion_witnesses': witnesses}


def optical_witnesses(meshes, bodies, yaw_center, pivot, lens, slope_x, slope_y):
    witnesses = []
    for y, p in [(0, -60), (45, -60), (90, -60), (120, -60)]:
        yaw, pitch = rotation('yaw', y), rotation('pitch', p)
        origin = transformed(np.array([pivot+lens]), 'pitch', yaw, pitch, yaw_center, pivot)[0]
        directions = product((-0.9, 0, 0.9), (-0.9, 0, 0.9))
        shapes = [(name, BVHTree.FromPolygons(transformed(points, bodies[name], yaw, pitch, yaw_center, pivot).tolist(),
                  [tuple(poly.vertices) for poly in bpy.data.objects[name].data.polygons]))
                  for name, points in meshes.items() if bodies[name] != 'pitch']
        for x, v in directions:
            local = np.array([x*slope_x, v*slope_y, -1])
            direction = yaw @ pitch @ (local / np.linalg.norm(local))
            hits = [(name, tree.ray_cast(origin, direction, OPTICAL_DEPTH_M)[3]) for name, tree in shapes]
            hits = [(name, d) for name, d in hits if d is not None]
            if hits:
                name, distance = min(hits, key=lambda hit: hit[1])
                witnesses.append({'yaw_deg': y, 'pitch_deg': p, 'normalized_image_position': [x, v],
                                  'part': name, 'distance_m': distance})
                break
    return witnesses


def source_check(meshes, bodies, yaw_center, pivot, lens, fov):
    scene = bpy.context.scene
    control = bpy.data.objects['C50_Controls']
    driver = bpy.data.objects['J29_yaw']
    cradle = bpy.data.objects['J29_pitch']
    camera = bpy.data.objects['U30 Optical Camera']
    assert abs(math.degrees(camera.data.angle)-fov[0]) < 1e-4
    for frame, y, p in ((1, 0, 0), (31, -95, -42), (61, -120, 60), (91, 120, 60), (121, 95, -42), (151, 0, 0)):
        scene.frame_set(frame)
        assert abs(driver.rotation_euler.z-math.radians(y)) < 1e-6
        assert abs(cradle.rotation_euler.x-math.radians(p)) < 1e-6
    control.animation_data_clear()
    peak = 0.0
    for y, p in product((-120, 0, 120), (-60, 0, 60)):
        control['Yaw degrees'], control['Pitch degrees'] = float(y), float(p)
        control.update_tag()
        bpy.context.view_layer.update()
        actual = geometry()
        yaw, pitch = rotation('yaw', y), rotation('pitch', p)
        lens_world = design([camera.matrix_world.translation])[0]
        direction = design([camera.matrix_world.to_3x3() @ Vector((0, 0, -1))])[0]
        expected_lens = transformed(np.array([pivot+lens]), 'pitch', yaw, pitch, yaw_center, pivot)[0]
        assert np.linalg.norm(lens_world-expected_lens) < 1e-5
        assert np.linalg.norm(direction-yaw @ pitch @ (0, 0, -1)) < 1e-5
        for name, src in meshes.items():
            expected = transformed(src, bodies[name], yaw, pitch, yaw_center, pivot)
            peak = max(peak, float(np.linalg.norm(expected-actual[name], axis=1).max()))
    assert peak < 1e-5, peak
    return peak


def export_check(source_meshes):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / 'C50.glb'))
    exported = geometry()
    assert exported.keys() == source_meshes.keys()
    assert bpy.data.objects['J29_pitch'].parent.name == 'J29_yaw'
    assert bpy.data.objects['U30_camera'].parent.name == 'J29_pitch'
    peak = 0.0
    for name, original in source_meshes.items():
        clone = exported[name]
        distances = np.linalg.norm(original[:, None, :] - clone[None, :, :], axis=2)
        peak = max(peak, float(distances.min(axis=0).max()), float(distances.min(axis=1).max()))
    assert peak < 1e-5, peak
    return peak


def main():
    model_path = MODELS / 'C50.blend'
    manifest_path = MODELS / 'C50.json'
    manifest = json.loads(manifest_path.read_text())
    bpy.ops.wm.open_mainfile(filepath=str(model_path))
    bpy.context.scene.frame_set(1)
    meshes = geometry()
    bodies = {name: group(bpy.data.objects[name]) for name in meshes}
    yaw_center = np.array(manifest['yaw_center'])
    pivot = yaw_center + manifest['pitch_center_yaw_local']
    lens = np.array(manifest['optical_origin_pitch_local'])
    grids = [np.arange(lo, hi+1, STEP_DEG) for lo, hi in manifest['limits_deg'].values()]
    fit_gaps = fits_from_geometry(meshes)
    sweep = clearance(meshes, bodies, *grids, yaw_center, pivot)
    optics = check_optics(meshes, bodies, *grids, yaw_center, pivot, lens, manifest['fov_deg_horizontal_vertical'])
    source_error = source_check(meshes, bodies, yaw_center, pivot, lens, manifest['fov_deg_horizontal_vertical'])
    export_error = export_check(meshes)
    result = {
        'geometry_result': 'pass' if sweep[0]['lower_bound_m'] > 0 else 'unresolved',
        'blend_sha256': hashlib.sha256(model_path.read_bytes()).hexdigest(),
        'glb_sha256': hashlib.sha256((MODELS / 'C50.glb').read_bytes()).hexdigest(),
        'step_deg': STEP_DEG, 'combined_sample_poses': math.prod(map(len, grids)),
        'translation_padding_m': PADDING_M, 'coaxial_fit_gaps_m': fit_gaps,
        'cross_body_pairs_checked': len(sweep), 'lowest_separation': sweep[0],
        'unresolved_pairs': [row for row in sweep if row['lower_bound_m'] <= 0],
        'optics': optics, 'source_pose_max_error_m': source_error, 'neutral_glb_max_error_m': export_error,
        'pair_bounds': sweep,
    }
    (MODELS / 'verification.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({key: value for key, value in result.items() if key != 'pair_bounds' and key != 'optics'}, indent=2))
    print(json.dumps({key: value for key, value in optics.items() if not key.startswith('per_pitch')}, indent=2))
    assert result['geometry_result'] == 'pass'


if __name__ == '__main__':
    main()
