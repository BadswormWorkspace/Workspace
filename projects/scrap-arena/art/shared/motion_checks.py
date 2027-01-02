"""Checks of how a base's parts meet and move, run by verify_base.py.

Folded in from the M2 bases plan's own scripts (evidence/m2-bases-checks/),
generalised over the wheeled bases and the pose set that WheelMotion
(game/scripts/robots/wheel_motion.gd) gives a wheel's view: every part of the
wheel's type moves by T(0, rise, 0) * steer * roll. Steer turns it about the
vertical axis through the wheel's footprint centre, only for a wheel ahead of
the base's centre of mass, by at most MAX_STEER degrees; rise is up to
+-TRAVEL. The suspension, body and every other part stay still.

  check_contact: within each type every part is joined to the others by parts
    within CONTACT_WITHIN, and the whole base by parts within CONTACT_ACROSS
    (the seam its cells leave between types), so no part floats;
  check_wheel_motion, for a base listed in WHEELED, for each wheel placement
    over the poses of POSES:
      - every vertex of the moving wheel lies in a keep-clear volume of the
        wheel's own type at that placement or of a type in `volumes`;
      - for a base with `keep_clear_free`, no part but the base's linkage has
        surface inside the wheel's keep-clear volumes, at its rest pose (for
        another base the parts that do are listed, and do not fail it);
      - every fixed linkage end near the wheel stays within GAP_LIMIT of the
        moving wheel, so a ball joint never lets go of its carrier;
      - no fixed part's surface crosses the moving tyre.
    One shared constant of wheel_linkage.py cannot then break a suspension
    while the other checks pass.

Everything is in Godot's space (x right, y up, -z forward, metres) and each
check returns (passed, line) pairs.
"""

import math

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

from attachments import CELL
from base_pipeline import copy_matrix, inside_keep_clear, part_objects, place_cell, unplace_point
from modelling import godot

CONTACT_WITHIN = 0.005
CONTACT_ACROSS = 0.010
MAX_STEER = 34.0
TRAVEL = 0.15
GAP_LIMIT = 0.03
SAMPLE = 0.02  # m between surface samples of a fixed part
AXLE_LIMIT = 0.01  # m an axle's end may stand off the hub's axis
NEAR = 0.6  # m round a wheel's cubes in which a fixed part counts as near it
STEERS = [-MAX_STEER + 2 * MAX_STEER * i / 8 for i in range(9)]
RISES = [-TRAVEL + 2 * TRAVEL * i / 4 for i in range(5)]

# The wheeled bases, by layout name: the module types of the wheels, of the
# fixed body, the parts of each fixed type that are suspension linkage (which
# may enter a wheel's keep-clear volumes and ends on its carrier), the parts
# of a wheel that are its tyre, and the types whose keep-clear volumes a
# moving wheel may also sweep (R07's steering volumes sit on its chassis), and
# whether the keep-clear volumes of the wheel are kept free of every part but
# the linkage. R07's are conservative cylinders round the wheel at its full
# travel, which its tool boxes, mud flaps and bed rails enter at a distance
# from the tyre that the tyre check measures instead.
WHEELED = {
    "r03": {
        "wheels": ("r03_wheel_front", "r03_wheel_rear"),
        "fixed": ("r03_chassis", "r03_helm", "r03_engine"),
        "linkage": {"r03_chassis": ("front_arms", "front_tie_rods"),
                    "r03_helm": (),
                    "r03_engine": ("rear_links", "drive_shafts", "shaft_boots")},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": True,
    },
    "r07": {
        "wheels": ("r07_wheel",),
        "fixed": ("r07_chassis", "r07_cab", "r07_bed"),
        "linkage": {"r07_chassis": ("front_arms", "steering", "middle_links", "middle_drive_shafts",
                                    "middle_shaft_boots", "rear_links", "rear_drive_shafts", "rear_shaft_boots"),
                    "r07_cab": (), "r07_bed": ()},
        "tyre": ("tyre", "tread"),
        "volumes": ("r07_chassis",),
        "keep_clear_free": False,
    },
    # No linkage: its axles are fixed parts that end inside the wheels. One
    # cylinder a wheel holds its spin, steering and travel, and the frame
    # enters it.
    "turbine_truck": {
        "wheels": ("turbine_wheel",),
        "fixed": ("turbine_chassis", "turbine_cab", "turbine_hold"),
        "linkage": {"turbine_chassis": ("axle_front", "axle_rear"), "turbine_cab": (), "turbine_hold": ()},
        "axles": ("axle_front", "axle_rear"),
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    # The turbine truck's wheel on a car: fixed axles that end inside the
    # wheels, and fenders inside the conservative volume.
    "spiked_coupe": {
        "wheels": ("coupe_wheel",),
        "fixed": ("coupe_hull", "coupe_cabin"),
        "linkage": {"coupe_hull": (), "coupe_cabin": ()},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    # Fixed axles that end inside the wheels, as on the coupe.
    "skull_buggy": {
        "wheels": ("buggy_wheel",),
        "fixed": ("buggy_hull", "buggy_cage"),
        "linkage": {"buggy_hull": (), "buggy_cage": ()},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    "fang_truck": {
        "wheels": ("fang_wheel",),
        "fixed": ("fang_hull", "fang_cab"),
        "linkage": {"fang_hull": (), "fang_cab": ()},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    # Fixed axles that end inside the wheels, as on the turbine truck.
    "locomotive": {
        "wheels": ("loco_wheel",),
        "fixed": ("loco_chassis", "loco_boiler", "loco_cab"),
        "linkage": {"loco_chassis": ("axles",), "loco_boiler": (), "loco_cab": ()},
        "axles": ("axles",),
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    "manta": {
        "wheels": ("manta_wheel",),
        "fixed": ("manta_hull", "manta_cab"),
        "linkage": {"manta_hull": (), "manta_cab": ()},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
    "raider": {
        "wheels": ("raider_wheel",),
        "fixed": ("raider_hull", "raider_cab"),
        "linkage": {"raider_hull": (), "raider_cab": ()},
        "tyre": ("tyre", "tread"),
        "volumes": (),
        "keep_clear_free": False,
    },
}


def fmt(values):
    return "(" + ", ".join(f"{v:.3f}" for v in values) + ")"


# --- Contact -----------------------------------------------------------------------

def contact_parts(types):
    """{type id: {part name: (vertices, BVH tree, lo, hi)}} of the drawn parts
    where they are modelled."""
    found = {}
    for type_id in types:
        found[type_id] = {}
        for obj in part_objects(type_id):
            verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
            if not verts:
                continue
            lo = Vector([min(v[i] for v in verts) for i in range(3)])
            hi = Vector([max(v[i] for v in verts) for i in range(3)])
            tree = BVHTree.FromPolygons(verts, [tuple(p.vertices) for p in obj.data.polygons])
            found[type_id][obj.name] = (verts, tree, lo, hi)
    return found


def part_gap(a, b, limit=0.3):
    """The distance between two parts: 0 when their surfaces cross, else the
    nearest vertex of either to the other's surface (more than `limit` when
    their boxes lie that far apart)."""
    va, ta, la, ha = a
    vb, tb, lb, hb = b
    box = max(max(la[k] - hb[k], lb[k] - ha[k], 0.0) for k in range(3))
    if box > limit:
        return box
    if ta.overlap(tb):
        return 0.0
    return min(min(tb.find_nearest(v)[3] for v in va), min(ta.find_nearest(v)[3] for v in vb))


def joined(names, gaps, limit):
    """The groups of names that parts within `limit` of each other join."""
    seen, groups = set(), []
    for start in names:
        if start in seen:
            continue
        stack, group = [start], []
        seen.add(start)
        while stack:
            name = stack.pop()
            group.append(name)
            for other in names:
                if other not in seen and gaps[(name, other)] <= limit:
                    seen.add(other)
                    stack.append(other)
        groups.append(sorted(group))
    return groups


def check_contact(types):
    parts = contact_parts(types)
    everything = {name: part for found in parts.values() for name, part in found.items()}
    names = sorted(everything)
    owner = {name: type_id for type_id, found in parts.items() for name in found}
    gaps = {}
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            gaps[(a, b)] = gaps[(b, a)] = part_gap(everything[a], everything[b])
    results = []
    for type_id, found in parts.items():
        members = sorted(found)
        groups = joined(members, gaps, CONTACT_WITHIN)
        if len(groups) <= 1:
            results.append((True, f"contact: {type_id}: its {len(members)} parts are joined by parts within "
                                  f"{CONTACT_WITHIN:g} m of each other"))
            continue
        for group in groups:
            rest = [n for n in members if n not in group]
            d, a, b = min((gaps[(a, b)], a, b) for a in group for b in rest)
            results.append((False, f"contact: {type_id}: {len(group)} parts from {group[0]} float, "
                                   f"{d:.4f} m from the nearest, {a} - {b}"))
    groups = joined(names, gaps, CONTACT_ACROSS)
    if len(groups) <= 1:
        results.append((True, f"contact: the base's {len(names)} parts are joined within {CONTACT_ACROSS:g} m"))
    else:
        for group in groups:
            results.append((False, f"contact: separate group of {len(group)} parts from {group[0]}, "
                                   f"in {owner[group[0]]}"))
    return results


# --- Wheel motion ------------------------------------------------------------------

def mesh_of(obj, matrix):
    """An object's evaluated vertices in Godot space under a Blender-space
    matrix, and its faces."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    world = matrix @ obj.matrix_world
    verts = [godot(world @ v.co) for v in mesh.vertices]
    mesh.calc_loop_triangles()
    tris = [tuple(t.vertices) for t in mesh.loop_triangles]
    faces = [tuple(p.vertices) for p in mesh.polygons]
    evaluated.to_mesh_clear()
    return verts, faces, tris


def islands(faces, count):
    """The faces grouped by the connected piece they belong to."""
    parent = list(range(count))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for f in faces:
        for a, c in zip(f, f[1:]):
            ra, rc = find(a), find(c)
            if ra != rc:
                parent[ra] = rc
    groups = {}
    for f in faces:
        groups.setdefault(find(f[0]), []).append(f)
    return list(groups.values())


def inside_mesh(tree, point):
    """True when a point lies inside a closed mesh: the majority of three rays
    cross its surface an odd number of times."""
    votes = 0
    for direction in (Vector((0.31, 0.83, 0.47)), Vector((-0.7, 0.2, 0.69)), Vector((0.1, -0.6, 0.79))):
        direction.normalize()
        origin, hits = point.copy(), 0
        for _ in range(64):
            hit = tree.ray_cast(origin, direction)
            if hit[0] is None:
                break
            hits += 1
            origin = hit[0] + direction * 1e-5
        votes += hits % 2
    return votes >= 2


def pose_matrix(centre, steer_deg, rise):
    """WheelMotion's T(rise) * steer about the footprint centre, in Godot space."""
    turn = Matrix.Rotation(math.radians(steer_deg), 4, "Y")
    steer = Matrix.Translation(centre) @ turn @ Matrix.Translation(-centre)
    return Matrix.Translation((0.0, rise, 0.0)) @ steer


def surface_samples(verts, tris, keep):
    """Points over a part's triangles every SAMPLE m, for triangles keep() accepts."""
    points = []
    for tri in tris:
        a, b, c = (verts[i] for i in tri)
        if not keep(a, b, c):
            continue
        n = max(1, math.ceil(max((a - b).length, (b - c).length, (c - a).length) / SAMPLE))
        for i in range(n + 1):
            for j in range(n + 1 - i):
                points.append(a + (b - a) * (i / n) + (c - a) * (j / n))
    return points


def fixed_parts(config, types):
    """[(type id, part name, vertices, faces, triangles, BVH tree)] of the
    fixed types at their origins, and the linkage ends among them:
    [(type id, part, centre of the end's outer face, its vertices)]. A tube
    end hidden inside another piece of its part (a link's end in its ball
    joint's housing) is not an end anyone sees."""
    fixed, ends = [], []
    for type_id in config["fixed"]:
        for obj in part_objects(type_id):
            verts, faces, tris = mesh_of(obj, Matrix.Identity(4))
            part = obj.name.split(".", 1)[1]
            fixed.append((type_id, part, verts, faces, tris, BVHTree.FromPolygons(verts, faces)))
            if part not in config["linkage"][type_id]:
                continue
            groups = islands(faces, len(verts))
            trees = [BVHTree.FromPolygons(verts, island) for island in groups]
            for n, island in enumerate(groups):
                centres = [sum((verts[i] for i in f), Vector()) / len(f) for f in island]
                k = max(range(len(island)), key=lambda j: abs(centres[j].x))
                if abs(centres[k].x) < 0.45:
                    continue
                if any(inside_mesh(tree, centres[k]) for m, tree in enumerate(trees) if m != n):
                    continue
                ends.append((type_id, part, centres[k], [verts[i] for i in island[k]]))
    return fixed, ends


def check_wheel_motion(name, types, design):
    config = WHEELED.get(name)
    if config is None:
        return []
    fixed, ends = fixed_parts(config, types)
    cells = [place_cell(p, c) for p in design if p["type"] != "core" for c in types[p["type"]]["cubes"]]
    mass_z = sum((c[2] + 0.5) * CELL for c in cells) / len(cells)
    results = []
    for wheel_type in config["wheels"]:
        origin = types[wheel_type]["origin"]
        own_volumes = types[wheel_type]["keep_clear"]
        wheel_objects = part_objects(wheel_type)
        for placement in [p for p in design if p["type"] == wheel_type]:
            footprint = [place_cell(placement, c) for c in types[wheel_type]["cubes"]]
            centre = Vector([sum((c[i] + 0.5) * CELL for c in footprint) / len(footprint) for i in range(3)])
            steers = centre.z < mass_z
            label = f"{wheel_type} at x {centre.x:+.2f}, z {centre.z:+.2f}"
            steer_list = STEERS if steers else (0.0,)
            place = copy_matrix(origin, placement)
            base = []
            for obj in wheel_objects:
                verts, faces, _tris = mesh_of(obj, place)
                base.append((obj.name.split(".", 1)[1], verts, faces))
            poses = [(s, r) for s in steer_list for r in RISES]
            results += wheel_pose_checks(label, config, types, placement, centre, base, poses, own_volumes)

            lo = Vector((min(c[0] for c in footprint), min(c[1] for c in footprint),
                         min(c[2] for c in footprint))) * CELL - Vector((NEAR,) * 3)
            hi = (Vector((max(c[0] for c in footprint), max(c[1] for c in footprint),
                          max(c[2] for c in footprint))) + Vector((1, 1, 1))) * CELL + Vector((NEAR,) * 3)
            nearby = [f for f in fixed if all(min(v[i] for v in f[2]) <= hi[i] and max(v[i] for v in f[2]) >= lo[i]
                                              for i in range(3))]
            results += wheel_surroundings_checks(label, config, placement, centre, base, poses, own_volumes,
                                                 fixed, ends, nearby, lo, hi)
    return results


def wheel_pose_checks(label, config, types, placement, centre, base, poses, own_volumes):
    """The moving wheel's vertices against the keep-clear volumes it may sweep."""
    extra = [(types[t]["origin"], types[t]["keep_clear"]) for t in config["volumes"]]
    outside, worst = 0, (-1.0, None)
    for steer_deg, rise in poses:
        motion = pose_matrix(centre, steer_deg, rise)
        for part, verts, _faces in base:
            for v in verts:
                moved = motion @ v
                own = unplace_point(placement, moved)
                if any(inside_keep_clear(vol, own) for vol in own_volumes):
                    continue
                if any(inside_keep_clear(vol, moved - Vector(origin) * CELL) for origin, vols in extra for vol in vols):
                    continue
                outside += 1
                clearance = min([own_depth(vol, own) for vol in own_volumes] or [0.0])
                if clearance > worst[0]:
                    worst = (clearance, (steer_deg, rise, part, fmt(moved)))
    if outside:
        line = (f"wheel motion: {label}: {outside} vertices of the moving wheel lie outside its keep-clear "
                f"volumes over {len(poses)} poses; the farthest, {worst[0]:.3f} m out, at steer/rise/part/point "
                f"{worst[1]}")
    else:
        line = (f"wheel motion: {label}: every vertex of the moving wheel lies in its keep-clear volumes over "
                f"{len(poses)} poses (steer to +-{MAX_STEER:g} degrees, rise +-{TRAVEL:g} m)")
    return [(outside == 0, line)]


def own_depth(volume, point):
    """How far a point lies outside a keep-clear volume (0 inside), for the
    farthest-vertex report: along its axis or from it, or per box side."""
    d = Vector(point) - Vector(volume["center"])
    if volume["shape"] == "box":
        return max(max(abs(d[i]) - volume["size"][i] / 2, 0.0) for i in range(3))
    axis = Vector(volume["axis"]).normalized()
    along = d.dot(axis)
    return max(abs(along) - volume["half_length"], (d - axis * along).length - volume["radius"], 0.0)


def wheel_surroundings_checks(label, config, placement, centre, base, poses, own_volumes, fixed, ends, nearby, lo, hi):
    """Fixed parts against the wheel's keep-clear volumes, its linkage ends and its tyre."""
    results = []

    def near(a, b, c):
        return all(min(a[i], b[i], c[i]) <= hi[i] and max(a[i], b[i], c[i]) >= lo[i] for i in range(3))

    intruders = {}
    for type_id, part, verts, _faces, tris, _tree in nearby:
        if part in config["linkage"][type_id]:
            continue
        for q in surface_samples(verts, tris, near):
            moved = unplace_point(placement, q)
            if any(inside_keep_clear(vol, moved) for vol in own_volumes):
                item = intruders.setdefault((type_id, part), [0, q])
                item[0] += 1
    if intruders:
        listed = "; ".join(f"{t}.{p}: {n} points, e.g. {fmt(q)}" for (t, p), (n, q) in sorted(intruders.items()))
        results.append((not config["keep_clear_free"],
                        f"wheel motion: {label}: parts other than the linkage have surface inside its "
                        f"keep-clear volumes: {listed}"
                        + ("" if config["keep_clear_free"] else " (listed, not failed: the volumes are conservative)")))
    else:
        results.append((True, f"wheel motion: {label}: no part but the linkage has surface inside its "
                              f"keep-clear volumes"))

    near_ends = [e for e in ends if (e[2].x < 0) == (centre.x < 0) and abs(e[2].z - centre.z) < 0.5]
    worst_gap, worst_at, worst_rim = -1.0, None, -1.0
    entered, least = set(), (9.0, None)
    tyre_verts, tyre_faces = [], []
    for part, verts, faces in base:
        if part in config["tyre"]:
            offset = len(tyre_verts)
            tyre_verts += verts
            tyre_faces += [tuple(i + offset for i in f) for f in faces]
    for steer_deg, rise in poses:
        motion = pose_matrix(centre, steer_deg, rise)
        moving = []
        for part, verts, faces in base:
            moved = [motion @ v for v in verts]
            moving.append((moved, BVHTree.FromPolygons(moved, faces)))

        def gap_of(point):
            gap = 9.0
            for _moved, tree in moving:
                if inside_mesh(tree, point):
                    return 0.0
                nearest = tree.find_nearest(point)
                if nearest[0] is not None:
                    gap = min(gap, nearest[3])
            return gap
        for _type_id, part, point, rim in near_ends:
            gap = gap_of(point)
            if gap > worst_gap:
                worst_gap, worst_at = gap, (steer_deg, rise, part, fmt(point))
            worst_rim = max(worst_rim, max(gap_of(q) for q in rim))
        moved_tyre = [motion @ v for v in tyre_verts]
        tyre_tree = BVHTree.FromPolygons(moved_tyre, tyre_faces)
        for type_id, part, verts, _faces, _tris, tree in nearby:
            if tree.overlap(tyre_tree):
                entered.add(f"{type_id}.{part}")
                continue
            d = min(tree.find_nearest(q)[3] for q in moved_tyre[::2])
            close = [q for q in verts if (q - centre).length < 1.6]
            if close:
                d = min(d, min(tyre_tree.find_nearest(q)[3] for q in close))
            if d < least[0]:
                least = (d, f"{type_id}.{part}")
    if near_ends:
        results.append((worst_gap <= GAP_LIMIT,
                        f"wheel motion: {label}: {len(near_ends)} linkage ends near it stay within {GAP_LIMIT:g} m of "
                        f"the moving wheel; the worst, {worst_gap:.3f} m, at steer/rise/part/point {worst_at}; "
                        f"its rim {worst_rim:.3f} m"))
    elif config["linkage"] and any(config["linkage"].values()):
        results.append((False, f"wheel motion: {label}: no linkage end lies near the wheel"))
    if "axles" in config:
        off = [math.hypot(p.y - centre.y, p.z - centre.z) for _t, part, p, _rim in near_ends if part in config["axles"]]
        results.append((bool(off) and max(off) <= AXLE_LIMIT,
                        f"wheel motion: {label}: {len(off)} axle ends near it; the farthest from the hub's axis, "
                        f"{max(off, default=9.0):.3f} m (limit {AXLE_LIMIT:g} m)"))
    if entered:
        results.append((False, f"wheel motion: {label}: fixed parts cross the moving tyre: {sorted(entered)}"))
    else:
        results.append((True, f"wheel motion: {label}: no fixed part crosses the moving tyre; the nearest, "
                              f"{least[1]}, is {least[0]:.3f} m away"))
    return results
