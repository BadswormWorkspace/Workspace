"""Silhouettes of the batch A variants at the size they have in the game (#85).

  python evidence/variants_readability.py <out folder>     (from projects/scrap-arena)

Needs Pillow and numpy; CPU only, no Blender and no Godot.

Variants: the orthographic L2 side and front renders in evidence/variants-a/.
The background is flat on each row, so the machine is what differs from the
row's first pixel. The side view's 1 m bar gives its pixels per metre; the
front view takes the scale that makes its silhouette as tall as the side one.
The part common to a machine's variants (present in all of them but one at most)
stands for the bare base; a variant's payload is what it has beyond it.

Today's vehicle has no such render: its silhouette is drawn from the game's
glbs, placed as art/vehicle/vehicle_layout.json places them.
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RENDERS = ROOT / "evidence" / "variants-a"
# camera_rig.gd: camera.fov = 70 (vertical), in a 1080 pixel high window.
FOCAL = 540 / np.tan(np.radians(35))
# 10 m close fight, 25 m mid range, 54 m from the player's spawn to wave 1.
DISTANCES = (10, 25, 54)
VARIANTS = {"R03": 5, "T05": 4, "M04": 6}
THRESHOLD = 40
VEHICLE_PPM = 250


def render_mask(path):
    """The machine's silhouette in a render, and the image's pixels."""
    a = np.asarray(Image.open(path).convert("RGB"), dtype=int)
    background = a[:, :1]
    mask = np.abs(a - background).sum(axis=2) > THRESHOLD
    # The ground: the lowest run of rows whose first pixel is not the sky's.
    other = np.abs(a[:, 0] - a[0, 0]).sum(axis=1) > THRESHOLD
    ground = int(np.argmax(other)) if other.any() else len(a)
    mask[ground:] = False
    return mask, ground


def bar(path, mask, ground):
    """(left end, length of 1 m) in pixels, from the side view's bar: its dark
    half is the leftmost thing on the row just above the ground, and the light
    half may run into a foot, so twice the dark half is read."""
    row = np.asarray(Image.open(path).convert("L"), dtype=int)[ground - 5]
    start = int(np.argmax(mask[ground - 5]))
    jumps = np.flatnonzero(np.abs(row[start + 5:] - np.median(row[start + 5:start + 25])) > 30)
    return start, 2 * (int(jumps[0]) + 5)


def without_front_bar(mask, ppm):
    """The front view without the bar's end, a low block apart from the machine."""
    columns = np.r_[0, mask.any(axis=0).astype(int), 0]
    edges = np.flatnonzero(np.diff(columns))
    for left, right in zip(edges[::2], edges[1::2]):
        rows = np.flatnonzero(mask[:, left:right].any(axis=1))
        if right - left < 0.2 * ppm and rows[-1] - rows[0] < 0.12 * ppm:
            mask[:, left:right] = False
    return mask


def crop(mask):
    ys, xs = np.nonzero(mask)
    return mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def resize(mask, factor):
    """The mask at factor times its size; a pixel is set if half covered."""
    size = (max(1, round(mask.shape[1] * factor)), max(1, round(mask.shape[0] * factor)))
    image = Image.fromarray((mask * 255).astype(np.uint8)).resize(size, Image.BOX)
    return np.asarray(image) >= 128


def align(masks):
    """The masks on one canvas, each shifted to overlap the first one best."""
    h = max(m.shape[0] for m in masks) + 200
    w = max(m.shape[1] for m in masks) + 200
    canvases = []
    for m in masks:
        c = np.zeros((h, w), bool)
        # The machines stand on the ground: align bottoms, centre across.
        c[h - 100 - m.shape[0]:h - 100, (w - m.shape[1]) // 2:][:, :m.shape[1]] = m
        canvases.append(c)
    reference = np.fft.rfft2(canvases[0])
    out = [canvases[0]]
    for c in canvases[1:]:
        score = np.fft.irfft2(reference * np.conj(np.fft.rfft2(c)), s=(h, w))
        dy, dx = np.unravel_index(np.argmax(score), score.shape)
        out.append(np.roll(c, (dy, dx), axis=(0, 1)))
    return out


def vehicle_triangles():
    """Today's vehicle as triangles in Godot's coordinates."""
    layout = json.loads((ROOT / "art/vehicle/vehicle_layout.json").read_text())
    cell = layout["cell_size"]
    found = []
    for placed in layout["design"]:
        entry = layout["types"].get(placed["type"])
        if entry is None:
            continue
        data = (ROOT / "game" / entry["model"].removeprefix("res://")).read_bytes()
        length = struct.unpack_from("<I", data, 12)[0]
        gltf = json.loads(data[20:20 + length])
        blob = data[28 + length:]

        def read(index):
            accessor = gltf["accessors"][index]
            view = gltf["bufferViews"][accessor["bufferView"]]
            kind = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[accessor["componentType"]]
            width = {"SCALAR": 1, "VEC3": 3}[accessor["type"]]
            if view.get("byteStride") not in (None, width * np.dtype(kind).itemsize):
                raise ValueError("interleaved buffer not handled")
            start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            return np.frombuffer(blob, kind, accessor["count"] * width, start).reshape(-1, width)

        # Yaw from the module's forward (-z) to its facing.
        fx, _fy, fz = placed["facing"]
        turn = np.array([[-fz, 0, -fx], [0, 1, 0], [fx, 0, -fz]])
        for node in gltf["nodes"]:
            if "mesh" not in node:
                continue
            if any(key in node for key in ("translation", "rotation", "scale", "matrix")):
                raise ValueError("node transform not handled")
            offset = np.array([int(v) for v in node["name"].split("_")[1:4]]) * cell
            for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
                points = read(primitive["attributes"]["POSITION"]) + offset
                points = points @ turn.T + (np.array(placed["cell"]) + 0.5) * cell
                found.append(points[read(primitive["indices"]).ravel()].reshape(-1, 3, 3))
    return np.concatenate(found)


def vehicle_mask(triangles, across):
    """The vehicle seen along an axis: across is 2 for the side, 0 for the front."""
    lo, hi = triangles.reshape(-1, 3).min(0), triangles.reshape(-1, 3).max(0)
    size = (int((hi - lo)[across] * VEHICLE_PPM) + 1, int((hi - lo)[1] * VEHICLE_PPM) + 1)
    image = Image.new("1", size)
    draw = ImageDraw.Draw(image)
    for t in triangles:
        draw.polygon([((p[across] - lo[across]) * VEHICLE_PPM, (hi[1] - p[1]) * VEHICLE_PPM) for p in t], fill=1)
    return np.array(image), hi - lo


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    triangles = vehicle_triangles()
    vehicle = {}
    for view, across in (("side", 2), ("front", 0)):
        vehicle[view], size = vehicle_mask(triangles, across)
    print(f"vehicle metres  width {size[0]:.2f}  height {size[1]:.2f}  length {size[2]:.2f}")

    sheets = {}
    for machine, count in VARIANTS.items():
        names = [f"{machine}-A{i}" for i in range(1, count + 1)]
        scaled, ppm = {"side": [], "front": []}, {}
        for name in names:
            path = RENDERS / f"{name}-l2-side.jpg"
            mask, ground = render_mask(path)
            start, ppm[name] = bar(path, mask, ground)
            mask[ground - round(0.075 * ppm[name]):ground, start:start + ppm[name] + 2] = False
            side = crop(mask)
            front = render_mask(RENDERS / f"{name}-l2-front.jpg")[0]
            # The front view's scale is near the side one's: enough to find the bar.
            front = crop(without_front_bar(front, ppm[name]))
            height = side.shape[0] / ppm[name]
            # Both views at VEHICLE_PPM, so every machine shares one scale.
            scaled["side"].append(resize(side, VEHICLE_PPM / ppm[name]))
            scaled["front"].append(resize(front, height * VEHICLE_PPM / front.shape[0]))
            width = front.shape[1] * height / front.shape[0]
            print(f"{name} metres  length {side.shape[1] / ppm[name]:.2f}  height {height:.2f}"
                  f"  width {width:.2f}  (bar {ppm[name]} px)")
        for view in ("side", "front"):
            aligned = align(scaled[view])
            base = np.sum(aligned, axis=0) >= count - 1
            sheets[machine, view] = (names, aligned)
            for distance in DISTANCES:
                factor = FOCAL / distance / VEHICLE_PPM
                small = [resize(m, factor) for m in aligned]
                payload = [int(resize(m & ~base, factor).sum()) for m in aligned]
                whole = [int(m.sum()) for m in small]
                closest = min((int((small[i] ^ small[j]).sum()), names[i], names[j])
                              for i in range(count) for j in range(i + 1, count))
                print(f"{machine} {view} {distance:>2} m  silhouette px "
                      f"{min(whole)}-{max(whole)}  payload px "
                      + " ".join(f"A{i + 1}={p}" for i, p in enumerate(payload))
                      + f"  closest pair {closest[1]}/{closest[2]} differs {closest[0]} px")
    for view in ("side", "front"):
        for distance in DISTANCES:
            factor = FOCAL / distance / VEHICLE_PPM
            small = resize(vehicle[view], factor)
            print(f"vehicle {view} {distance:>2} m  {small.shape[1]}x{small.shape[0]} px  area {int(small.sum())}")
        sheet(out, view, vehicle[view], sheets)


def sheet(out, view, vehicle, sheets):
    """Black silhouettes at their real pixel size at each distance, enlarged
    four times without smoothing so that each game pixel stays visible."""
    rows = [("vehicle", [("today", vehicle)])]
    for machine in VARIANTS:
        names, masks = sheets[machine, view]
        rows.append((machine, [(n, crop_to(m, masks)) for n, m in zip(names, masks)]))
    zoom, columns = 4, max(len(items) for _, items in rows)
    for distance in DISTANCES:
        factor = FOCAL / distance / VEHICLE_PPM
        small = [(title, [(n, resize(m, factor)) for n, m in items]) for title, items in rows]
        cw = max(m.shape[1] for _, items in small for _, m in items) * zoom + 24
        heights = [max(m.shape[0] for _, m in items) * zoom + 30 for _, items in small]
        page = Image.new("L", (cw * columns, sum(heights)), 225)
        draw = ImageDraw.Draw(page)
        top = 0
        for (_title, items), height in zip(small, heights):
            for column, (name, m) in enumerate(items):
                image = Image.fromarray(np.where(m, 0, 225).astype(np.uint8))
                image = image.resize((image.width * zoom, image.height * zoom), Image.NEAREST)
                page.paste(image, (column * cw + 12, top + height - 6 - image.height))
                draw.text((column * cw + 12, top + 6), name, fill=0)
            top += height
        page.save(out / f"silhouettes-{view}-{distance}m.png", optimize=True)


def crop_to(mask, group):
    """The mask cut to the box of the whole group, so a row keeps its alignment."""
    ys, xs = np.nonzero(np.any(group, axis=0))
    return mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


if __name__ == "__main__":
    main()
