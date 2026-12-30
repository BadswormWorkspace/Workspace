"""Compare an R03 layout with the one at an earlier commit.

Run from the repository root:

    python projects/scrap-arena/evidence/r03_layout_diff.py <commit>

It prints, for each body and wheel type, whether the ports, the skin anchors
and the keep-clear volumes are the same as at <commit>, and then whether the
skin anchors are the same apart from their `offset`, the depth of the surface
below the cell face, which follows the surface's shape. R03's layout has no
pivots: its steering is the game's.
"""
import json
import subprocess
import sys
from pathlib import Path

LAYOUT = "projects/scrap-arena/art/r03/r03_layout.json"


def anchors_without_offset(anchors):
    return [{key: value for key, value in anchor.items() if key != "offset"} for anchor in anchors]


def main(commit):
    old = json.loads(subprocess.run(["git", "show", f"{commit}:{LAYOUT}"], check=True, capture_output=True,
                                    text=True).stdout)
    new = json.loads(Path(LAYOUT).read_text(encoding="utf-8"))
    same = True
    for type_id, before in old["types"].items():
        after = new["types"][type_id]
        for key in ("ports", "anchors", "keep_clear"):
            equal = before[key] == after[key]
            print(f"{type_id}.{key}: {'same' if equal else 'DIFFERENT'}")
            if key == "anchors" and not equal:
                equal = anchors_without_offset(before[key]) == anchors_without_offset(after[key])
                print(f"{type_id}.anchors without offset: {'same' if equal else 'DIFFERENT'}")
            same = same and equal
    print("design:", "same" if old["design"] == new["design"] else "DIFFERENT")
    print("names and positions: " + ("same" if same and old["design"] == new["design"] else "DIFFERENT"))


if __name__ == "__main__":
    main(sys.argv[1])
