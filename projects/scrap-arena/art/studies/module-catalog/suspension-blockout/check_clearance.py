"""Audit the saved C46 mesh using Blender's background Python runtime."""

import hashlib
import json
import math
import sys
from dataclasses import dataclass
from itertools import combinations
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree


HERE = Path(__file__).resolve().parent
PADDING_M = 2e-6
STEP_DEG = 0.25
SPINS_DEG = (0, 7.5, 15, 22.5, 45, 90, 180, 270)

# These are named connections. The two coaxial fits are measured separately.
BASE_INTERFACES = {
    frozenset(('rim', 'stationary_spindle')): 'coaxial spindle fit',
    frozenset(('J25_spring', 'spring_upper_anchor')): 'fixed spring end attachment',
    frozenset(('J25_spring', 'spring_lower_anchor')): 'moving spring end attachment',
}

# Fixed unit projection axes. One disjoint projection suffices to prove separation.
YZ_ANGLES = np.arange(16) * math.pi / 16
AXES = np.array([(1, 0, 0), *((0, math.cos(a), math.sin(a)) for a in YZ_ANGLES)])


def design(vectors):
    data = np.array([tuple(vector) for vector in vectors], dtype=float)
    return data[:, [0, 2, 1]] * (1, 1, -1)


def rotate_x(points, radians):
    c, s = math.cos(radians), math.sin(radians)
    return points @ np.array([(1, 0, 0), (0, c, s), (0, -s, c)])


@dataclass
class Part:
    name: str
    body: str
    vertices: np.ndarray
    polygons: list
    sin_delta: np.ndarray | None = None
    cos_delta: np.ndarray | None = None

    def pose(self, angle, spin, pivot, wheel, arm_frame=False):
        if self.body == 'spring':
            return self.vertices + math.sin(angle) * self.sin_delta + (1 - math.cos(angle)) * self.cos_delta
        points = self.vertices
        if self.body == 'wheel':
            points = wheel + rotate_x(points - wheel, spin)
        if self.body in ('arm', 'wheel') and not arm_frame:
            points = pivot + rotate_x(points - pivot, angle)
        return points

    def interval_motion(self, pivot, wheel):
        if self.body == 'spring':
            return (np.linalg.norm(self.sin_delta, axis=1) + np.linalg.norm(self.cos_delta, axis=1)).max()
        if self.body == 'arm':
            return np.linalg.norm((self.vertices - pivot)[:, 1:], axis=1).max()
        if self.body == 'wheel':
            return np.linalg.norm((wheel - pivot)[1:]) + self.wheel_radius(wheel)
        return 0.0

    def wheel_radius(self, wheel):
        return np.linalg.norm((self.vertices - wheel)[:, 1:], axis=1).max()


def read_parts(model):
    bpy.ops.wm.open_mainfile(filepath=str(model))
    scene = bpy.context.scene
    scene.frame_set(1)
    assert abs(bpy.data.objects['J25_arm'].rotation_euler.x) < 1e-8
    assert abs(bpy.data.objects['U24_wheel'].rotation_euler.x) < 1e-8
    parts = []
    for obj in bpy.data.objects:
        if obj.type != 'MESH':
            continue
        ancestors = []
        parent = obj.parent
        while parent:
            ancestors.append(parent.name)
            parent = parent.parent
        assert 'C46' in ancestors, obj.name
        world = obj.matrix_world
        vertices = design(world @ v.co for v in obj.data.vertices)
        faces = [tuple(face.vertices) for face in obj.data.polygons]
        if obj.name == 'J25_spring':
            keys = obj.data.shape_keys.key_blocks
            basis = design(world @ v.co for v in keys['Basis'].data)
            sin_delta = design(world @ v.co for v in keys['SinTravel'].data) - basis
            cos_delta = 100 * (design(world @ v.co for v in keys['CosTravel'].data) - basis)
            parts.append(Part(obj.name, 'spring', basis, faces, sin_delta, cos_delta))
        else:
            body = ('wheel' if 'U24_wheel' in ancestors else
                    'arm' if 'J25_arm' in ancestors else 'fixed')
            parts.append(Part(obj.name, body, vertices, faces))
    assert {part.body for part in parts} == {'fixed', 'arm', 'wheel', 'spring'}
    return parts


def projection_bounds(part, angle, pivot, wheel, arm_frame, slack):
    points = part.pose(angle, 0, pivot, wheel, arm_frame)
    projected = points @ AXES.T
    low, high = projected.min(axis=0), projected.max(axis=0)
    if part.body == 'wheel':
        center = wheel if arm_frame else pivot + rotate_x(wheel - pivot, angle)
        spread = part.wheel_radius(wheel)
        low[1:] = (center @ AXES.T)[1:] - spread
        high[1:] = (center @ AXES.T)[1:] + spread
    # X is invariant for all motions in this source, including the spring morphs.
    low[1:] -= slack
    high[1:] += slack
    return low, high


def separating_gap(a, b):
    return np.maximum(b[0] - a[1], a[0] - b[1]).max()


def investigate(a, b, angles, pivot, wheel, arm_frame):
    spins = SPINS_DEG if 'wheel' in (a.body, b.body) else (0,)
    hits = []
    for degrees in angles:
        angle = math.radians(degrees)
        for spin in spins:
            vertices_a, vertices_b = [part.pose(angle, math.radians(spin), pivot, wheel, arm_frame)
                                      for part in (a, b)]
            if np.maximum(vertices_a.min(0) - vertices_b.max(0), vertices_b.min(0) - vertices_a.max(0)).max() > 0:
                continue
            trees = [BVHTree.FromPolygons(vertices.tolist(), part.polygons)
                     for part, vertices in ((a, vertices_a), (b, vertices_b))]
            intersections = trees[0].overlap(trees[1])
            if intersections:
                # BVH overlap confirms intersecting triangles. It also reports
                # surface contact, so this is not a penetration-depth estimate.
                hits.append((float(degrees), spin, len(intersections)))
    return hits


def cross_2d(a, b):
    return a[0]*b[1] - a[1]*b[0]


def face_radius_lower_bound(part, center):
    # Project each face into the plane normal to the spin axis. The distance
    # from the origin to its convex hull bounds the distance to the face.
    projected = (part.vertices - center)[:, 1:]
    minimum = math.inf
    for face in part.polygons:
        points = projected[list(face)]
        # These modeled faces are triangles and planar convex quads. Fan
        # triangles also cover the collapsed line projections of axial faces.
        for i in range(1, len(points)-1):
            a, b, c = points[[0, i, i+1]]
            signed = [cross_2d(a, b), cross_2d(b, c), cross_2d(c, a)]
            if abs(cross_2d(b-a, c-a)) > 1e-12 and (min(signed) >= 0 or max(signed) <= 0):
                return 0.0
            for u, v in ((a,b), (b,c), (c,a)):
                edge = v-u
                squared = edge @ edge
                along = float(np.clip(-u @ edge / squared, 0, 1)) if squared > 1e-20 else 0.0
                minimum = min(minimum, math.hypot(*(u + along*edge)))
    return minimum


def coaxial_fit(parts, shaft_name, ring_name, center):
    shaft, ring = [parts[name].vertices - center for name in (shaft_name, ring_name)]
    outer = np.linalg.norm(shaft[:, 1:], axis=1).max()
    ring_radii = np.linalg.norm(ring[:, 1:], axis=1)
    inner = ring_radii.min()
    bore = ring[ring_radii < inner + PADDING_M, 1:]
    assert inner > 0 and np.ptp(ring_radii) > 0.005, ring_name
    angles = np.unique(np.round(np.arctan2(bore[:, 1], bore[:, 0]), 6))
    assert len(angles) >= 16, ring_name
    max_step = np.diff(np.append(angles, angles[0] + math.tau)).max()
    assert max_step < 0.3, ring_name
    # The inradius of the faceted hole is smaller than the radius at its vertices.
    return round(float(inner * math.cos(max_step / 2) - outer - PADDING_M), 8)


def main():
    revision = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'r1'
    if revision not in ('r1', 'r2'):
        raise ValueError(f'Unsupported C46 revision: {revision}')
    model_dir = HERE / 'models' if revision == 'r1' else HERE / 'models/r2'
    model_path, manifest_path = (model_dir / name for name in ('C46.blend', 'C46.json'))
    manifest = json.loads(manifest_path.read_text())
    pivot = np.array(manifest['pivot'])
    wheel = pivot + np.array(manifest['wheel_center_arm_local'])
    start, stop = manifest['arm_limits_deg']
    count = math.ceil((stop - start) / STEP_DEG)
    angles = np.linspace(start, stop, count + 1)
    radians = np.radians(angles)
    half_step = math.radians((stop - start) / count) / 2
    parts = read_parts(model_path)
    by_name = {part.name: part for part in parts}
    bearings = [name for name in by_name if name.startswith('pivot_bearing')]
    assert len(bearings) == (1 if revision == 'r1' else 2), bearings
    interfaces = BASE_INTERFACES | {frozenset(('arm_pivot', bearing)): 'coaxial pivot fit' for bearing in bearings}
    for pair in interfaces:
        assert pair <= by_name.keys(), pair
    audit = []
    for a, b in combinations(parts, 2):
        if a.body == b.body or frozenset((a.name, b.name)) in interfaces:
            continue
        arm_frame = {a.body, b.body} == {'arm', 'wheel'}
        gaps = []
        for angle in (0,) if arm_frame else radians:
            bounds = [projection_bounds(part, angle, pivot, wheel, arm_frame,
                                         0 if arm_frame else half_step * part.interval_motion(pivot, wheel))
                      for part in (a, b)]
            gaps.append(float(separating_gap(*bounds) - PADDING_M))
        row = {'parts': [a.name, b.name], 'bodies': [a.body, b.body]}
        gap = min(gaps)
        method = 'projected interval separation'
        if gap <= 0 and arm_frame:
            if a.body == 'wheel':
                rotating, stationary = a, b
            else:
                rotating, stationary = b, a
            radius_gap = face_radius_lower_bound(rotating, wheel) - stationary.wheel_radius(wheel) - PADDING_M
            if radius_gap > 0:
                gap, method = radius_gap, 'separate radial bands about wheel axis'
        if gap > 0:
            row.update(status='separated_throughout', lower_bound_m=round(gap, 8), method=method)
        else:
            candidates = [0] if arm_frame else [angle for angle, gap in zip(angles, gaps) if gap <= 0]
            hits = investigate(a, b, candidates, pivot, wheel, arm_frame)
            row.update(status='surface_intersection' if hits else 'unresolved',
                       checked_arm_samples=len(candidates), surface_hits=len(hits))
            if hits:
                row.update(arm_samples_with_hits_deg=[min(h[0] for h in hits), max(h[0] for h in hits)],
                           witness=dict(zip(('arm_deg', 'wheel_deg', 'overlapping_face_pairs'), hits[len(hits)//2])),
                           arm_frame=arm_frame)
        audit.append(row)

    anchor = np.array(manifest['spring_moving_arm_local'])
    fixed = np.array(manifest['spring_fixed'])
    lengths = [np.linalg.norm(fixed - pivot - rotate_x(anchor, q)) for q in radians]
    fits = {
        'pivot_radial_gap_lower_bound_m': min(coaxial_fit(by_name, 'arm_pivot', bearing, pivot) for bearing in bearings),
        'spindle_radial_gap_lower_bound_m': coaxial_fit(by_name, 'stationary_spindle', 'rim', wheel),
    }
    summary = {status: sum(row['status'] == status for row in audit)
               for status in ('separated_throughout', 'surface_intersection', 'unresolved')}
    result = {
        'study': 'C46 cross-body clearance',
        'revision': revision,
        'blend_sha256': hashlib.sha256(model_path.read_bytes()).hexdigest(),
        'manifest_sha256': hashlib.sha256(manifest_path.read_bytes()).hexdigest(),
        'mesh_count': len(parts),
        'arm_range_deg': [start, stop],
        'arm_step_deg': STEP_DEG,
        'numerical_padding_m': PADDING_M,
        'wheel_projection_envelope': 'all spin angles',
        'wheel_diagnostic_samples_deg': SPINS_DEG,
        'spring_anchor_distance_m_at_min_neutral_max_arm': [lengths[0], lengths[count//2], lengths[-1]],
        'wheel_vertical_travel_m': float(2 * (wheel - pivot)[2] * math.sin(radians[-1])),
        'named_interfaces': [{'parts': sorted(pair), 'purpose': reason} for pair, reason in interfaces.items()],
        'coaxial_fits': fits,
        'summary': summary,
        'pairs': audit,
    }
    output = HERE / f'evidence/C46-clearance-{revision}.json'
    output.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({**summary, **fits, 'flagged': [row for row in audit if row['status'] != 'separated_throughout']}, indent=2))


if __name__ == '__main__':
    main()
