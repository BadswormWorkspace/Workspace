"""Draw the M0 candidate symbol sheets as SVG files for the Workspace card.

Hands are drawn as the mirrored preview shows them: the right hand, palm toward
the camera, thumb on the left. Runes are drawn as strokes with a start dot and
an end arrow. Run with any Python 3:

    python projects/tenmark/design/make_symbol_sheets.py

It writes into workspace/2026-12-25_ninjutsu-game-ee349b0e/candidates/.
"""

from __future__ import annotations

import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "workspace" / "2026-12-25_ninjutsu-game-ee349b0e" / "candidates"

PANEL_W, PANEL_H, GAP = 300, 320, 16
OUTLINE, SKIN, FOLDED, PAD = "#3b332c", "#ead8c5", "#c8ab90", "#f5e6d6"
INK, ACCENT, START = "#2b2520", "#2f6fb3", "#2e8b57"
BACKGROUND, BORDER = "#f6f3ee", "#d8d0c6"
FONT = "font-family=\"Segoe UI, Arial, sans-serif\""

FINGER_BASES = {"index": (114, 152), "middle": (141, 147), "ring": (167, 149), "little": (192, 157)}
FINGER_LENGTHS = {"index": 72, "middle": 80, "ring": 74, "little": 58}
SPREAD_ANGLES = {"index": -14, "middle": -4, "ring": 6, "little": 16}
TOGETHER_ANGLES = {"index": -4, "middle": -1, "ring": 2, "little": 5}
THUMB_BASE = (104, 214)


def _tip(base, length, angle_deg):
    a = math.radians(angle_deg)
    return base[0] + length * math.sin(a), base[1] - length * math.cos(a)


def _stroke(d: str, fill_color: str, width: int = 22) -> str:
    return (
        f'<path d="{d}" fill="none" stroke="{OUTLINE}" stroke-width="{width + 4}" stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="{d}" fill="none" stroke="{fill_color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def _line(a, b) -> str:
    return f"M {a[0]:.1f} {a[1]:.1f} L {b[0]:.1f} {b[1]:.1f}"


def hand(fingers: dict[str, str], thumb: str, spread: bool = True) -> str:
    """fingers: name -> "up", "folded" or "bent"; thumb: "out", "across", "holds", "to-middle", "to-index"."""
    angles = SPREAD_ANGLES if spread else TOGETHER_ANGLES
    parts = [
        f'<rect x="120" y="226" width="68" height="62" rx="18" fill="{SKIN}" stroke="{OUTLINE}" stroke-width="4"/>',
        f'<rect x="96" y="140" width="112" height="108" rx="30" fill="{SKIN}" stroke="{OUTLINE}" stroke-width="4"/>',
    ]
    for name, state in fingers.items():
        base = FINGER_BASES[name]
        if state == "up":
            tip = _tip(base, FINGER_LENGTHS[name], angles[name])
            parts.append(_stroke(_line(base, tip), SKIN))
        elif state == "bent":
            tip = _tip(base, FINGER_LENGTHS[name] * 0.55, angles[name])
            parts.append(_stroke(_line(base, tip), SKIN))
            parts.append(f'<ellipse cx="{tip[0]:.1f}" cy="{tip[1] + 3:.1f}" rx="7" ry="5" fill="{PAD}" stroke="{OUTLINE}" stroke-width="2"/>')
            mid = ((base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2)
            parts.append(f'<path d="M {mid[0] - 8:.1f} {mid[1]:.1f} h 16" stroke="{OUTLINE}" stroke-width="2"/>')
        elif state == "folded":
            tip = (base[0], base[1] + 18)
            parts.append(_stroke(_line(base, tip), FOLDED, 20))
        elif state == "to-middle":
            parts.append(_stroke(f"M {base[0]} {base[1]} Q {base[0] + 2} {base[1] - 62} {base[0] - 26} {base[1] - 40}", SKIN))
        elif state == "to-index":
            parts.append(_stroke(f"M {base[0]} {base[1]} Q {base[0] + 2} {base[1] - 50} {base[0] - 20} {base[1] - 34}", SKIN))
    tx, ty = THUMB_BASE
    thumb_paths = {
        "out": f"M {tx} {ty} L {tx - 46} {ty - 48}",
        "across": f"M {tx} {ty} Q {tx + 20} {ty - 10} {tx + 50} {ty - 22}",
        "holds": f"M {tx} {ty} Q {tx + 40} {ty - 6} {tx + 80} {ty - 34}",
        "to-middle": f"M {tx} {ty} Q {tx - 34} {ty - 60} {FINGER_BASES['middle'][0] - 26} {FINGER_BASES['middle'][1] - 40}",
        "to-index": f"M {tx} {ty} Q {tx - 36} {ty - 50} {FINGER_BASES['index'][0] - 20} {FINGER_BASES['index'][1] - 34}",
    }
    parts.append(_stroke(thumb_paths[thumb], SKIN))
    return "".join(parts)


def arrow_head(x, y, angle_deg, color=ACCENT, size=14) -> str:
    a = math.radians(angle_deg)
    left = (x - size * math.cos(a - 0.45), y - size * math.sin(a - 0.45))
    right = (x - size * math.cos(a + 0.45), y - size * math.sin(a + 0.45))
    return f'<path d="M {left[0]:.1f} {left[1]:.1f} L {x:.1f} {y:.1f} L {right[0]:.1f} {right[1]:.1f}" fill="none" stroke="{color}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'


def rune(points: list[tuple[float, float]], closed: bool = False) -> str:
    d = f"M {points[0][0]} {points[0][1]} " + " ".join(f"L {x} {y}" for x, y in points[1:])
    if closed:
        d += f" L {points[0][0]} {points[0][1]}"
    end, before = (points[0], points[-1]) if closed else (points[-1], points[-2])
    angle = math.degrees(math.atan2(end[1] - before[1], end[0] - before[0]))
    sx, sy = points[0]
    return (
        f'<path d="{d}" fill="none" stroke="{ACCENT}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
        + arrow_head(end[0], end[1], angle, size=20)
        + f'<circle cx="{sx}" cy="{sy}" r="10" fill="{START}"/>'
    )


def circle_points(cx, cy, r, start_deg=-90, sweep=330, steps=48):
    return [
        (round(cx + r * math.cos(math.radians(start_deg + sweep * i / steps)), 1),
         round(cy + r * math.sin(math.radians(start_deg + sweep * i / steps)), 1))
        for i in range(steps + 1)
    ]


def lasso_points():
    line = [(60, 250), (165, 145)]
    loop = [(round(190 + 34 * math.cos(math.radians(a)), 1), round(120 + 34 * math.sin(math.radians(a)), 1))
            for a in range(135, 135 + 340, 12)]
    return line + loop


def panel(x: int, y: int, title: str, caption: str, body: str, scale: float = 1.0, dx: float = 0, dy: float = 0) -> str:
    return (
        f'<g transform="translate({x} {y})">'
        f'<rect width="{PANEL_W}" height="{PANEL_H}" rx="14" fill="{BACKGROUND}" stroke="{BORDER}" stroke-width="2"/>'
        f'<text x="16" y="32" {FONT} font-size="21" font-weight="700" fill="{INK}">{title}</text>'
        f'<g transform="translate({dx} {dy}) scale({scale})">{body}</g>'
        f'<text x="16" y="{PANEL_H - 16}" {FONT} font-size="14" fill="{INK}">{caption}</text>'
        "</g>"
    )


def sheet(name: str, title: str, panels: list[tuple], columns: int = 2) -> None:
    rows = math.ceil(len(panels) / columns)
    width = GAP + columns * (PANEL_W + GAP)
    height = 56 + rows * (PANEL_H + GAP)
    body = []
    for i, args in enumerate(panels):
        col, row = i % columns, i // columns
        body.append(panel(GAP + col * (PANEL_W + GAP), 56 + row * (PANEL_H + GAP), *args))
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">'
        f'<rect width="{width}" height="{height}" fill="#ffffff"/>'
        f'<text x="{GAP}" y="36" {FONT} font-size="22" font-weight="700" fill="{INK}">{title}</text>'
        + "".join(body) + "</svg>\n"
    )
    (OUT / name).write_text(svg, encoding="utf-8")


def place(drawing: str, x: float, y: float, mirrored: bool = False) -> str:
    """Place a right-hand drawing; mirrored gives the left hand as the preview shows it."""
    flip = " translate(300 0) scale(-1 1)" if mirrored else ""
    return f'<g transform="translate({x} {y}){flip}">{drawing}</g>'


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    folded3 = {"middle": "folded", "ring": "folded", "little": "folded"}
    open_hand = hand({"index": "up", "middle": "up", "ring": "up", "little": "up"}, "out")
    fork = hand({"index": "up", "middle": "up", "ring": "folded", "little": "folded"}, "holds")

    trail = (f'<path d="M 99 70 C 70 40, 40 60, 30 30" fill="none" stroke="{ACCENT}" stroke-width="4" stroke-dasharray="6 7"/>'
             + arrow_head(30, 30, -110, size=14))
    push = "".join(
        f'<path d="M {230 + 14 * i} {110 - 6 * i} q 18 60 0 120" fill="none" stroke="{ACCENT}" stroke-width="5" stroke-linecap="round"/>'
        for i in range(3)
    ) + f'<path d="M 270 290 L 270 200" stroke="{ACCENT}" stroke-width="5" stroke-linecap="round"/>' + arrow_head(270, 196, -90)
    sheet("reserved-poses.svg", "Reserved poses: pen and deflect", [
        ("Pen", "index out, held while drawing a rune",
         hand({"index": "up", **folded3}, "across") + trail, 0.78, 34, 46),
        ("Deflect (proposed)", "open palm to the camera, raised fast",
         open_hand + push, 0.78, 20, 46),
    ])

    sheet("one-hand-seals.svg", "One-hand seals: candidates", [
        ("Fork", "index and middle out, spread", fork, 0.78, 34, 46),
        ("Trident", "three middle fingers out", hand({"index": "up", "middle": "up", "ring": "up", "little": "folded"}, "holds"), 0.78, 34, 46),
        ("Anchor", "thumb and little finger out", hand({"index": "folded", "middle": "folded", "ring": "folded", "little": "up"}, "out"), 0.78, 40, 46),
        ("Claw", "all fingers bent halfway", hand({"index": "bent", "middle": "bent", "ring": "bent", "little": "bent"}, "out"), 0.78, 40, 46),
        ("Loop", "thumb meets middle; others out", hand({"index": "up", "middle": "to-middle", "ring": "up", "little": "up"}, "to-middle"), 0.78, 40, 46),
        ("Pinch", "thumb meets index; others folded", hand({"index": "to-index", **folded3}, "to-index"), 0.78, 40, 46),
    ])

    fist = hand({"index": "folded", **folded3}, "across")
    horns = hand({"index": "up", "middle": "folded", "ring": "folded", "little": "up"}, "across")
    sheet("two-hand-seals.svg", "Two-hand seals: candidates", [
        ("Anvil", "two fists side by side, touching", place(fist, 38, 0, True) + place(fist, 146, 0), 0.62, 0, 40),
        ("Pillar", "one fist on top of the other", place(fist, 94, 0, True) + place(fist, 92, -128), 0.62, 0, 100),
        ("Crown", "index and little finger out, both hands", place(horns, 14, 0, True) + place(horns, 170, 0), 0.62, 0, 30),
    ])

    sheet("runes.svg", "Runes: candidates (drawn with the pen pose)", [
        ("Line", "orientation: the stroke's direction", rune([(60, 200), (240, 200)]), 1.0, 0, 0),
        ("Ring", "closed loop; no orientation", rune(circle_points(150, 160, 85)), 1.0, 0, 0),
        ("Wedge", "orientation: where the point faces", rune([(60, 240), (150, 80), (240, 240)]), 1.0, 0, 0),
        ("Zigzag", "orientation: start to end", rune([(60, 90), (230, 130), (70, 190), (240, 240)]), 1.0, 0, 0),
        ("Box", "closed square; no orientation", rune([(70, 80), (230, 80), (230, 240), (70, 240), (70, 90)]), 1.0, 0, 0),
        ("Lasso", "orientation: the tail's direction", rune(lasso_points()), 1.0, 0, 0),
    ])
    for path in sorted(OUT.glob("*.svg")):
        print(path.relative_to(ROOT), path.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
