"""Scratch checks of R07 beyond verify_base: port normals, port and hanger
cells, module adjacency to the core, measured size, anchors, stale glbs.

blender -b --factory-startup -P check_r07.py -- <layout> <blend> <models dir>
"""

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
layout_path, blend_path, models_dir = Path(args[0]), Path(args[1]), Path(args[2])
sys.path.insert(0, str(layout_path.resolve().parents[1] / "shared"))
from attachments import CELL, SurfaceCaster  # noqa: E402
from base_pipeline import copy_matrix, part_objects, place_cell, read_build  # noqa: E402

layout = json.loads(layout_path.read_text(encoding="utf-8"))
bpy.ops.wm.open_mainfile(filepath=str(blend_path))
build = read_build()
types, design = layout["types"], layout["design"]

# Occupied cells, by type, over every placement, and the core.
owner = {}
for placement in design:
    if placement["type"] == "core":
        continue
    for cube in types[placement["type"]]["cubes"]:
        owner[place_cell(placement, cube)] = placement["type"]
for cell in build["core_cells"]:
    owner[tuple(cell)] = "core"


def check(ok, line):
    print(("PASS " if ok else "FAIL ") + line)


# 1. Ports and hangers: the cell is a cube of the right type, p sits by it, n
#    points out (the cell beyond n is free; the surface under p faces n; a ray
#    from p out along n meets nothing of the base for 0.3 m).
everything = SurfaceCaster([(obj, Matrix.Identity(4)) for type_id in types for obj in part_objects(type_id)])
for type_id, entry in types.items():
    origin = Vector(entry["origin"])
    own = SurfaceCaster([(obj, Matrix.Identity(4)) for obj in part_objects(type_id, solid_only=True)])
    points = [("port", p) for p in entry["ports"]] + [("hanger", a) for a in entry["anchors"] if a["kind"] == "hanger"]
    for kind, item in points:
        cell = tuple(int(entry["origin"][i] + item["cell"][i]) for i in range(3))
        p = Vector(item["p"]) + origin * CELL
        n = Vector(item["n"])
        lo, hi = Vector(cell) * CELL, (Vector(cell) + Vector((1, 1, 1))) * CELL
        axis = [i for i in range(3) if abs(n[i]) > 0.5][0]
        face = hi[axis] if n[axis] > 0 else lo[axis]
        offset = (p[axis] - face) * n[axis]
        across = all(lo[i] - 1e-6 <= p[i] <= hi[i] + 1e-6 for i in range(3) if i != axis)
        beyond = tuple(cell[i] + int(round(n[i])) for i in range(3))
        hit = own.cast(p + n * 0.05, -n, 0.2)
        facing = None if hit is None else hit[1].dot(n)
        out = everything.cast(p + n * 0.01, n, 0.3)
        out_name = None if out is None else out[2].name
        ok = (owner.get(cell) == type_id and across and abs(offset) <= 0.5 and beyond not in owner
              and facing is not None and facing > 0.99 and (out is None or not out[2].get("solid", False)))
        check(ok, f"{kind} {type_id}/{item['id']}: cell {cell} is {owner.get(cell)}, p {tuple(round(c, 3) for c in p)}"
                  f" within the face across: {across}, offset from the grid face {offset:+.3f} m, cell beyond n "
                  f"{beyond} is {owner.get(beyond, 'free')}, surface under p faces n by {facing if facing is None else round(facing, 3)}, "
                  f"out along n for 0.3 m meets {out_name}")

# 2. Every type links to the core through shared faces.
dirs = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
groups = {}
for index, placement in enumerate(design):
    if placement["type"] == "core":
        groups[index] = {tuple(c) for c in build["core_cells"]}
    else:
        groups[index] = {place_cell(placement, c) for c in types[placement["type"]]["cubes"]}
links = {i: set() for i in groups}
for i in groups:
    for j in groups:
        if i < j and any(tuple(c[k] + d[k] for k in range(3)) in groups[j] for c in groups[i] for d in dirs):
            links[i].add(j)
            links[j].add(i)
core_index = [i for i, p in enumerate(design) if p["type"] == "core"][0]
seen, todo = {core_index}, [core_index]
while todo:
    for j in links[todo.pop()]:
        if j not in seen:
            seen.add(j)
            todo.append(j)
for i, placement in enumerate(design):
    names = sorted(f"{design[j]['type']}@{tuple(design[j]['cell'])}" for j in links[i])
    check(i in seen, f"link {placement['type']}@{tuple(placement['cell'])}: shares a face with {names}")

# 3. Measured size over every placement's pieces, with and without the ports'
#    markers.
def measure(skip_markers):
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for placement in design:
        if placement["type"] == "core":
            continue
        matrix = copy_matrix(types[placement["type"]]["origin"], placement)
        for obj in part_objects(placement["type"]):
            if skip_markers and obj.name.split(".", 1)[1].startswith("port_"):
                continue
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            world = matrix @ obj.matrix_world
            for v in mesh.vertices:
                w = world @ v.co
                g = Vector((w.x, w.z, -w.y))
                lo = Vector(map(min, lo, g))
                hi = Vector(map(max, hi, g))
            evaluated.to_mesh_clear()
    return lo, hi


for skip in (False, True):
    lo, hi = measure(skip)
    print(f"size {'without' if skip else 'with'} the port markers: x {lo.x:.3f}..{hi.x:.3f} ({hi.x - lo.x:.3f} m wide), "
          f"y {lo.y:.3f}..{hi.y:.3f} ({hi.y - lo.y:.3f} m high), z {lo.z:.3f}..{hi.z:.3f} ({hi.z - lo.z:.3f} m long)")

# 4. Anchors.
for type_id, entry in types.items():
    kinds = {}
    for anchor in entry["anchors"]:
        kinds.setdefault(anchor["kind"], []).append(anchor)
    print(f"anchors {type_id}: " + ", ".join(f"{k} {len(v)}" for k, v in sorted(kinds.items())))
    for anchor in entry["anchors"]:
        cell = tuple(int(entry["origin"][i] + anchor["cell"][i]) for i in range(3))
        p = Vector(anchor["p"]) + Vector(entry["origin"]) * CELL
        print(f"  {anchor['kind']} {anchor['id']} cell {cell} p {tuple(round(c, 3) for c in p)} n {anchor['n']} "
              f"offset {anchor['offset'] if anchor['offset'] is None else round(anchor['offset'], 3)}")

# 5. No stale glb.
expected = {f"{t}.glb" for t in types}
present = {path.name for path in models_dir.glob("*.glb")}
check(present == expected, f"glbs in {models_dir.name}: {sorted(present)}, expected {sorted(expected)}")

# 6. The centre of mass with equal cube masses, with and without the core, and
#    each wheel's footprint centre against it (WheelMotion steers a wheel whose
#    footprint centre is ahead of it, at a lower z).
cells = {"core": [tuple(c) for c in build["core_cells"]]}
for placement in design:
    if placement["type"] != "core":
        cells.setdefault(placement["type"], []).extend(place_cell(placement, c) for c in types[placement["type"]]["cubes"])
body = [c for t, cs in cells.items() if t != "core" for c in cs]
for label, group in (("without the core", body), ("with the core", body + cells["core"])):
    z = sum((c[2] + 0.5) * CELL for c in group) / len(group)
    print(f"centre of mass {label}: z {z:+.3f} m over {len(group)} cubes")
mass_z = sum((c[2] + 0.5) * CELL for c in body) / len(body)
for placement in design:
    if placement["type"] != "r07_wheel":
        continue
    cs = [place_cell(placement, c) for c in types["r07_wheel"]["cubes"]]
    lo = [min(c[i] for c in cs) for i in range(3)]
    hi = [max(c[i] for c in cs) for i in range(3)]
    centre = [(lo[i] + hi[i] + 1) * CELL / 2 for i in range(3)]
    print(f"wheel at {tuple(placement['cell'])} facing {tuple(placement['facing'])}: footprint centre "
          f"({centre[0]:+.2f}, {centre[1]:.2f}, {centre[2]:+.2f}), {mass_z - centre[2]:+.3f} m ahead of the centre "
          f"of mass: {'steers' if centre[2] < mass_z else 'does not steer'}")

# 7. Parts reaching outside their type's cubes: the cells their faces' centres
#    lie in that are not cubes of the type, at the placement where it is
#    modelled, and who owns those cells.
depsgraph = bpy.context.evaluated_depsgraph_get()
for type_id, entry in types.items():
    origin = tuple(entry["origin"])
    own = {tuple(origin[i] + c[i] for i in range(3)) for c in entry["cubes"]}
    for obj in sorted(part_objects(type_id), key=lambda o: o.name):
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        found = set()
        for poly in mesh.polygons:
            w = obj.matrix_world @ poly.center
            g = (w.x, w.z, -w.y)
            found.add(tuple(int(math.floor(g[i] / CELL)) for i in range(3)))
        evaluated.to_mesh_clear()
        outside = sorted(found - own)
        if outside:
            owners = sorted({owner.get(c, "free") for c in outside})
            print(f"outside {obj.name}: {len(outside)} cells, owned by {owners}: {outside[:6]}"
                  + (" ..." if len(outside) > 6 else ""))
