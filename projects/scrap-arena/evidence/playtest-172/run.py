"""Runs probe.gd over the cases of issue #172 and writes one CSV row a run.

python run.py <godot console exe> <game folder> <build label> <out.csv> [--waves 3]
The game folder must be imported first (godot --headless --import).
"""
import argparse
import concurrent.futures
import csv
import pathlib
import re
import subprocess

PROBE = pathlib.Path(__file__).resolve().with_name("probe.gd")
FIELDS = ["build", "waves_arg", "policy", "design", "aim", "seed", "outcome", "arena_s",
          "waves", "kills", "attacks", "armed_s", "disarmed_s", "longest_pause",
          "first_attack", "first_core_hit", "core_left", "script_errors"]


def cases():
    for design in ("vehicle", "tank"):
        yield "idle", design, "center", 1
        for policy in ("stand", "circle", "dodge"):
            for aim in ("center", "core"):
                yield policy, design, aim, 1
        for seed in range(1, 6):
            yield "circle", design, "sweep", seed


def run(args, case):
    policy, design, aim, seed = case
    command = [args.godot, "--headless", "--fixed-fps", "60", "--path", args.game,
               "-s", str(PROBE), "--", f"policy={policy}", f"design={design}",
               f"aim={aim}", f"seed={seed}", "limit=400"]
    if args.waves:
        command.append(f"waves={args.waves}")
    out = subprocess.run(command, capture_output=True, text=True, timeout=900)
    text = out.stdout + out.stderr
    metric = re.search(r"^METRIC (.*)$", text, re.M)
    row = dict(build=args.build, waves_arg=args.waves, policy=policy, design=design,
               aim=aim, seed=seed, script_errors=text.count("SCRIPT ERROR"))
    row.update(dict(pair.split("=") for pair in metric.group(1).split())
               if metric else {"outcome": f"no METRIC, exit {out.returncode}"})
    return row


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("godot")
    parser.add_argument("game")
    parser.add_argument("build")
    parser.add_argument("out")
    parser.add_argument("--waves", default="")
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        rows = list(pool.map(lambda case: run(args, case), cases()))
    with open(args.out, "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, FIELDS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    for row in rows:
        print(" ".join(str(row.get(f, "")) for f in FIELDS))


if __name__ == "__main__":
    main()
