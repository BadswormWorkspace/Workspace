"""Check that the proposed audit covers every Scrap Arena asset, and count it.

  python projects/scrap-arena/art/audit/check_audit.py            the table by group
  python projects/scrap-arena/art/audit/check_audit.py --files    every path with its class
  python projects/scrap-arena/art/audit/check_audit.py --copies   paths with the same content

Reads assets.manifest and audit.tsv; touches no asset. Exit code 1 if a path
has no rule, a rule matches nothing, or a rule holds an unknown word.
"""

import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
CLASSES = ("keep", "adapt", "rework", "reclassify")
FACTIONS = ("scavengers", "fortress", "martians", "neutral", "none")
STEPS = ("1", "2", "3", "4")


def rows(path):
    for line in path.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            yield line.split("\t")


def main():
    rules, problems = [], []
    for fields in rows(Path(__file__).with_name("audit.tsv")):
        if len(fields) != 6 or fields[2] not in CLASSES or fields[3] not in FACTIONS or fields[4] not in STEPS:
            problems.append(f"bad rule: {fields}")
            continue
        rules.append((re.compile(fields[0]), *fields))

    assets = [(path, digest) for digest, _, path in rows(ROOT / "assets.manifest") if "scrap-arena/" in path]
    used, table, copies = Counter(), defaultdict(Counter), defaultdict(list)
    for path, digest in assets:
        copies[digest].append(path)
        rule = next((r for r in rules if r[0].search(path)), None)
        if rule is None:
            problems.append(f"no rule: {path}")
            continue
        _, pattern, group, kind, faction, step, _ = rule
        used[pattern] += 1
        table[(step, group, kind, faction)][Path(path).suffix[1:]] += 1
        if "--files" in sys.argv:
            print(f"{kind}\t{faction}\t{step}\t{path}")
    problems += [f"rule matches nothing: {r[1]}" for r in rules if not used[r[1]]]

    if "--copies" in sys.argv:
        for paths in copies.values():
            if len(paths) > 1:
                print("\n".join(paths) + "\n")
    if len(sys.argv) == 1:
        print(f"{'step':5}{'group':32}{'class':12}{'faction':12}files")
        for key in sorted(table):
            print(f"{key[0]:5}{key[1]:32}{key[2]:12}{key[3]:12}" + ", ".join(f"{n} {s}" for s, n in sorted(table[key].items())))
        by_class = Counter()
        for (_, _, kind, _), kinds in table.items():
            by_class[kind] += sum(kinds.values())
        print("\n" + ", ".join(f"{kind} {by_class[kind]}" for kind in CLASSES)
              + f"; paths {len(assets)}, different contents {len(copies)}")
        print("faction martians: " + str(sum(sum(k.values()) for key, k in table.items() if key[3] == "martians")))
    print("\n".join(problems) or "every path has a rule and every rule a path", file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
