"""Compare an M04 layout with the one at an earlier commit.

Run from the repository root:

    python projects/scrap-arena/evidence/m04_layout_diff.py <commit>

It prints, for each type of the model, whether the ports, the pivots (position,
axis and limits), the skin anchors, the keep-clear volumes and the cubes are the
same as at <commit>, and then, when the anchors differ, whether they are the
same apart from their `offset`, the depth of the surface below the cell face,
which follows the surface's shape. It lists the anchors whose offset changed.
"""
import json
import subprocess
import sys
from pathlib import Path

LAYOUT = "projects/scrap-arena/art/m04/m04_layout.json"
KEYS = ("cubes", "ports", "pivot", "keep_clear", "anchors")


def anchors_without_offset(anchors):
    return [{key: value for key, value in anchor.items() if key != "offset"} for anchor in anchors]


def main(commit):
    old = json.loads(subprocess.run(["git", "show", f"{commit}:{LAYOUT}"], check=True, capture_output=True,
                                    text=True).stdout)
    new = json.loads(Path(LAYOUT).read_text(encoding="utf-8"))
    same = old["design"] == new["design"] and set(old["types"]) == set(new["types"])
    for type_id, before in old["types"].items():
        after = new["types"][type_id]
        for key in KEYS:
            equal = before.get(key) == after.get(key)
            print(f"{type_id}.{key}: {'same' if equal else 'DIFFERENT'}")
            if key == "anchors" and not equal:
                equal = anchors_without_offset(before[key]) == anchors_without_offset(after[key])
                print(f"{type_id}.anchors without offset: {'same' if equal else 'DIFFERENT'}")
                moved = {a["id"]: a["offset"] for a in after[key]}
                for anchor in before[key]:
                    if moved.get(anchor["id"]) != anchor["offset"]:
                        print(f"  {anchor['id']}: offset {anchor['offset']:.4f} -> {moved.get(anchor['id'])}")
            same = same and equal
    print("design:", "same" if old["design"] == new["design"] else "DIFFERENT")
    print("names and positions: " + ("same" if same else "DIFFERENT"))


if __name__ == "__main__":
    main(sys.argv[1])
