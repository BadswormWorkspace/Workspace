"""Samples the inside of every face of every part of each type of a saved base
and measures how far each sample lies outside that type's occupancy hulls in
the layout: verify_base checks vertices only, so a face across two hulls' seam
can bulge out between them.

  blender -b --factory-startup -P face_occupancy.py -- <layout.json> <blend> [spacing]

run from projects/scrap-arena/game/, whose ../art/shared it imports.

Each evaluated triangle (modifiers applied, module space, as verify_base reads
parts) is sampled on a barycentric grid at most `spacing` apart (default
0.01 m), corners and edges included. Prints, per type, the sample count, the
worst distance out and where, and how many samples lie beyond 0.02 m; exits 1
if any does.
"""

import json
import math
import sys
from pathlib import Path

import bpy
import numpy



def grid(n):
    """Barycentric (u, v) pairs of a triangle's grid n steps along each edge."""
    return numpy.array([(i / n, j / n) for i in range(n + 1) for j in range(n + 1 - i)])


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    layout_path, blend_path = args[0], args[1]
    spacing = float(args[2]) if len(args) > 2 else 0.01
    layout = json.loads(Path(layout_path).read_text(encoding="utf-8"))
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    shared = Path("../art/shared").resolve()
    sys.path.insert(0, str(shared))
    from attachments import CELL
    from base_pipeline import part_objects
    from modelling import godot
    from base_pipeline import convex_hull, hull_planes
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from verify_base import OCCUPANCY_TOLERANCE

    def outside_distances(points, hulls, chunk=200000):
        # As verify_base's: the farthest plane's distance bounds the true
        # distance from below and is <= 0 inside; the exact distance to a
        # hull's surface is found only for points outside every hull, and
        # only for hulls whose bound is below the best found so far.
        planes = []
        for corners in hulls:
            found = hull_planes(corners)
            planes.append((numpy.array([tuple(n) for n, _d in found], dtype=float).reshape(-1, 3),
                           numpy.array([d for _n, d in found], dtype=float)))
        distances = numpy.zeros(len(points))
        trees = {}
        for start in range(0, len(points), chunk):
            block = points[start:start + chunk]
            bounds = numpy.array([(block @ normals.T - offsets).max(axis=1) for normals, offsets in planes])
            for i in numpy.nonzero(bounds.min(axis=0) > 0.0)[0]:
                best = numpy.inf
                for k in numpy.argsort(bounds[:, i]):
                    if bounds[k, i] >= best:
                        break
                    if k not in trees:
                        bm = convex_hull(hulls[k])
                        trees[k] = BVHTree.FromBMesh(bm)
                        bm.free()
                    best = min(best, trees[k].find_nearest(Vector(block[i]))[3])
                distances[start + i] = best
        return distances

    depsgraph = bpy.context.evaluated_depsgraph_get()
    failed = False
    for type_id, entry in layout["types"].items():
        hulls = [shape["points"] for shape in entry.get("occupancy") or [] if len(shape.get("points") or []) >= 4]
        shift = numpy.array(entry["origin"], dtype=float) * CELL
        chunks, owners = [], []
        triangles = 0
        for obj in part_objects(type_id):
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            mesh.calc_loop_triangles()
            verts = numpy.array([tuple(godot(obj.matrix_world @ v.co)) for v in mesh.vertices], dtype=float)
            verts -= shift
            tris = numpy.array([tuple(tri.vertices) for tri in mesh.loop_triangles], dtype=int).reshape(-1, 3)
            evaluated.to_mesh_clear()
            if not len(tris):
                continue
            a, b, c = verts[tris[:, 0]], verts[tris[:, 1]], verts[tris[:, 2]]
            longest = numpy.maximum.reduce([numpy.linalg.norm(b - a, axis=1), numpy.linalg.norm(c - b, axis=1),
                                            numpy.linalg.norm(a - c, axis=1)])
            steps = numpy.maximum(1, numpy.ceil(longest / spacing)).astype(int)
            for n in numpy.unique(steps):
                pick = steps == n
                uv = grid(int(n))
                pa, pb, pc = a[pick], b[pick], c[pick]
                found = (pa[:, None, :] + (pb - pa)[:, None, :] * uv[None, :, 0:1]
                         + (pc - pa)[:, None, :] * uv[None, :, 1:2]).reshape(-1, 3)
                chunks.append(found)
                owners += [obj.name] * len(found)
            triangles += len(tris)
        points = numpy.concatenate(chunks)
        distances = outside_distances(points, hulls)
        far = int(numpy.argmax(distances))
        out = int(numpy.count_nonzero(distances > OCCUPANCY_TOLERANCE))
        outside = int(numpy.count_nonzero(distances > 0.0))
        if outside:
            where = ", ".join(f"{c:.3f}" for c in points[far])
            worst = f"worst {float(distances[far]):.4f} m out at ({where}) of {owners[far]}"
        else:
            worst = "none outside them"
        status = "PASS" if out == 0 else "FAIL"
        failed |= out > 0
        print(f"{status} faces in occupancy: {type_id}: {len(points)} samples on {triangles} triangles "
              f"(at most {spacing:g} m apart) against {len(hulls)} hulls; {outside} outside every hull, "
              f"{out} beyond {OCCUPANCY_TOLERANCE:g} m; {worst}")
    sys.exit(1 if failed else 0)


main()
