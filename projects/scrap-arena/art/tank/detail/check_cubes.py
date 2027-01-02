"""Checks the detailed tank against the game's: the same cube names in each module, then the cubes removed one at
a time to look for pieces left hanging. CPU only (numpy), reads the exported GLBs of both.

    python check_cubes.py

A surface piece is a connected run of triangles inside one cube; two pieces hold each other when their surfaces
come within about 2 cm. With a cube gone, every group that no longer touches the main body is hanging.
"""
import json
import struct
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2]
STEP = 0.02


def glb_pieces(path):
    """name of node -> (vertices, triangles)."""
    raw = path.read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + length])
    blob = raw[28 + length:]

    def read(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        kind = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[acc["componentType"]]
        width = {"SCALAR": 1, "VEC3": 3}[acc["type"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        assert view.get("byteStride") in (None, width * kind().itemsize)
        return np.frombuffer(blob, kind, acc["count"] * width, start).reshape(-1, width)

    found = {}
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        assert not {"translation", "rotation", "scale", "matrix"} & set(node)
        vertices, triangles, base = [], [], 0
        for primitive in doc["meshes"][node["mesh"]]["primitives"]:
            v = read(primitive["attributes"]["POSITION"]).astype(float)
            triangles.append(read(primitive["indices"]).reshape(-1, 3).astype(np.int64) + base)
            vertices.append(v)
            base += len(v)
        found[node["name"]] = (np.vstack(vertices), np.vstack(triangles))
    return found


def root(parent, i):
    while parent[i] != i:
        parent[i] = parent[parent[i]]
        i = parent[i]
    return i


def sample(a, b, c):
    """Points over a triangle, about STEP apart."""
    n = int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / STEP) + 1
    i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1))
    keep = i + j <= n
    return a + (b - a) * (i[keep] / n)[:, None] + (c - a) * (j[keep] / n)[:, None]


def analyse(models, layout):
    pieces = {name: glb_pieces(models / f"{name}.glb") for name in layout["types"]}
    cube_of, area, cloud, middle = [], [], [], []
    for number, placed in enumerate(layout["design"]):
        name = placed["type"]
        if name not in pieces:
            continue
        origin = np.array(placed["cell"], float)
        turn = np.array([-1.0, 1.0, -1.0]) if placed["facing"] == [0, 0, 1] else np.ones(3)
        for local in layout["types"][name]["cubes"]:
            node = "cell_%d_%d_%d" % tuple(local)
            if node not in pieces[name]:
                continue
            vertices, triangles = pieces[name][node]
            world = (origin + 0.5) * 0.5 + turn * (vertices + np.array(local) * 0.5)
            same = np.unique(np.round(world / 0.001).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
            parent = list(range(same.max() + 1))
            for t in same[triangles]:
                for other in t[1:]:
                    parent[root(parent, other)] = root(parent, t[0])
            groups = {}
            for t, corners in zip(triangles, same[triangles]):
                groups.setdefault(root(parent, corners[0]), []).append(world[t])
            for tris in groups.values():
                tris = np.array(tris)
                cube_of.append(f"{number}:{name}:{node}")
                area.append(float(np.linalg.norm(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), axis=1).sum() / 2))
                middle.append(tris.reshape(-1, 3).mean(axis=0))
                cloud.append(np.unique(np.floor(np.vstack([sample(*t) for t in tris]) / STEP).astype(np.int64), axis=0))
    cells = {}
    for i, points in enumerate(cloud):
        for key in map(tuple, points):
            cells.setdefault(key, set()).add(i)
    touches = [set() for _ in cloud]
    near = [(x, y, z) for x in (0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if (x, y, z) >= (0, 0, 0)]
    for (x, y, z), here in cells.items():
        around = set(here)
        for dx, dy, dz in near:
            around |= cells.get((x + dx, y + dy, z + dz), set())
        for i in here:
            touches[i] |= around
        for i in around:
            touches[i] |= here
    return cube_of, np.array(area), middle, touches


def hanging(cube_of, area, touches, gone):
    left = [i for i, cube in enumerate(cube_of) if cube != gone]
    parent = {i: i for i in left}
    for i in left:
        for j in touches[i]:
            if j in parent:
                parent[root(parent, j)] = root(parent, i)
    groups = {}
    for i in left:
        groups.setdefault(root(parent, i), []).append(i)
    main = max(groups.values(), key=lambda g: area[g].sum())
    return [g for g in groups.values() if g is not main]


if __name__ == "__main__":
    layout = json.loads((GAME / "art/tank/tank_layout.json").read_text(encoding="utf-8"))
    for name in layout["types"]:
        game, detail = (set(glb_pieces(folder / f"{name}.glb")) for folder in (GAME / "game/data/models/tank", HERE / "models"))
        print(f"{name}: {len(game)} cubes in the game's model, {len(detail)} in the detailed one, "
              f"{'same names' if game == detail else 'DIFFERENT: ' + str(sorted(game ^ detail))}")
    for tag, models in (("game", GAME / "game/data/models/tank"), ("detail", HERE / "models")):
        cube_of, area, middle, touches = analyse(models, layout)
        whole = hanging(cube_of, area, touches, None)
        base = {frozenset(g) for g in whole}
        print(f"{tag}: {len(set(cube_of))} cubes, {len(cube_of)} pieces; hanging with nothing removed: {len(whole)} "
              f"groups, {sum(area[g].sum() for g in whole):.2f} m2")
        worst = []
        for cube in sorted(set(cube_of)):
            new = [g for g in hanging(cube_of, area, touches, cube) if frozenset(g) not in base]
            if new:
                worst.append((sum(area[g].sum() for g in new), len(new), cube))
        worst.sort(reverse=True)
        print(f"{tag}: cubes whose removal leaves something hanging: {len(worst)}; "
              f"of them under 0.5 m2 (small parts): {sum(w[0] < 0.5 for w in worst)}")
        for size, groups, cube in [w for w in worst if w[0] >= 0.5]:
            print(f"  {cube}: {groups} groups, {size:.2f} m2")
