"""Counts the triangles of the structure kit's cube meshes, without Godot (issue #219).

    python -I kit_faces.py <game folder>

The folder is projects/scrap-arena/game of a checkout that holds the kit's
models: in Git up to 0a2c1aa, from the asset store after that. One CSV line for
each piece type, then their sum, not weighted by how often a type is placed.
A triangle lies "between two cubes" when all of it is on a cell face that the
type has a cube on both sides of. Among those, the ones of the cut material
are where the model was sliced through: hidden while both cubes stand.
"""
import json
import re
import struct
import sys
from pathlib import Path

game = Path(sys.argv[1])
HALF, EPS = 0.25, 1e-3
SIZE = {5121: ("B", 1), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def glb(path):
    data = path.read_bytes()
    n = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + n])
    blob = data[20 + n + 8:]

    def read(i):
        a = doc["accessors"][i]
        view = doc["bufferViews"][a["bufferView"]]
        code, width = SIZE[a["componentType"]]
        wide = WIDE[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride") or width * wide
        return [struct.unpack_from("<%d%s" % (wide, code), blob, start + k * stride) for k in range(a["count"])]

    return doc, read


def triangles(doc, read, mesh):
    for prim in doc["meshes"][mesh]["primitives"]:
        pos = read(prim["attributes"]["POSITION"])
        idx = [v[0] for v in read(prim["indices"])] if "indices" in prim else list(range(len(pos)))
        name = doc["materials"][prim["material"]]["name"] if "material" in prim else ""
        for k in range(0, len(idx), 3):
            yield name, [pos[j] for j in idx[k:k + 3]]


rows = []
for tres in sorted((game / "data/structures").glob("*.tres")):
    text = tres.read_text(encoding="utf-8")
    paths = dict((i, p) for p, i in re.findall(r'\[ext_resource [^\]]*path="res://([^"]+)" id="([^"]+)"', text))
    use = {key: paths[m.group(1)] for key in ("cube_model", "model") if (m := re.search(r'^%s = ExtResource\("([^"]+)"\)' % key, text, re.M))}
    if "cube_model" not in use:
        continue
    doc, read = glb(game / use["cube_model"])
    cells = {}
    for node in doc["nodes"]:
        if node.get("name", "").startswith("cell_") and "mesh" in node:
            cells[tuple(int(v) for v in node["name"].split("_")[1:4])] = node["mesh"]
    total = cut = inner = inner_cut = 0
    for cell, mesh in cells.items():
        for name, tri in triangles(doc, read, mesh):
            total += 1
            cut += name == "cut"
            for axis in range(3):
                for sign in (-1, 1):
                    if all(abs(p[axis] - sign * HALF) < EPS for p in tri):
                        other = list(cell)
                        other[axis] += sign
                        if tuple(other) in cells:
                            inner += 1
                            inner_cut += name == "cut"
    whole = 0
    if "model" in use:
        doc2, read2 = glb(game / use["model"])
        for node in doc2["nodes"]:
            if "mesh" in node:
                whole += sum(1 for _ in triangles(doc2, read2, node["mesh"]))
    rows.append((tres.stem, len(cells), total, cut, inner, whole, inner_cut))

print("type,cubes,tris_cube_mesh,tris_cut_material,tris_between_two_cubes,tris_uncut_model,cut_tris_between_two_cubes")
for r in rows:
    print(",".join(str(v) for v in r))
t = [sum(r[i] for r in rows) for i in range(1, 7)]
print("SUM," + ",".join(str(v) for v in t))
