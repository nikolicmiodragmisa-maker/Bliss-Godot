"""Reproduce a fixed-workload sight benchmark, or check existing measurements.

python tests/benchmark_sight.py NEW_DIRECTORY --engine GODOT_EXE --pack GAME_PCK
python tests/benchmark_sight.py EXISTING_DIRECTORY
"""
import argparse
import csv
import json
import math
import statistics
import subprocess
import sys
from collections import defaultdict
from pathlib import Path


CASES = [
    (1, 0, "active"), (10, 0, "active"), (100, 0, "active"), (10, 90, "active"),
    (10, 240, "active"), (10, 490, "active"), (10, 240, "sleep"), (10, 490, "sleep"),
]


def workloads(profile=False):
    # Alternate order to reduce bias from warm-up and clock changes.
    for i, cases in enumerate((CASES, CASES[::-1], CASES[3:] + CASES[:3]), 1):
        if profile:
            cases = [(10, 490, m) for m in ("active", "skin_off", "display_off", "frozen_pose", "passive")]
            cases.extend([(100, 0, "active"), (100, 0, "hidden")])
            if i == 2:
                cases.reverse()
            elif i == 3:
                cases = cases[3:] + cases[:3]
        else:
            yield f"c-geometry-{i}", ("queries",)
        for near, far, mode in cases:
            yield f"c-perf-{near}-{far}-{mode}-{i}", (near, far, mode)


def record(folder, engine, pack, profile=False):
    folder.mkdir(parents=True, exist_ok=False)
    script = Path(__file__).resolve().with_name("sight_cost.gd")
    options = {}
    if sys.platform == "win32":
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = subprocess.SW_HIDE
        options.update(startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW)
    for name, args in workloads(profile):
        display = ["--headless"] if len(args) == 1 else ["--windowed", "--disable-vsync"]
        cmd = [engine, "--audio-driver", "Dummy", "--log-file", folder / f"{name}-engine.log",
               "--quit-after", "6000", *display, "--resolution", "1280x720", "--main-pack", pack,
               "--script", script, "--fixed-fps", "60", "--", folder / f"{name}.csv", *map(str, args)]
        with (folder / f"{name}-console.log").open("xb") as log:
            subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=120, **options)


def summarize(groups, expected):
    result = {}
    for label, values in groups.items():
        values.sort()
        if len(values) != expected or values[0] <= 0:
            raise ValueError(label)
        result[label] = dict(samples=len(values), median_ms=statistics.median(values) / 1000,
                             p95_ms=values[math.ceil(0.95 * len(values)) - 1] / 1000)
    return result


def report(folder, profile=False):
    geometry = defaultdict(list)
    frames = defaultdict(list)
    for name, args in workloads(profile):
        log = (folder / f"{name}-console.log").read_text(encoding="utf8")
        if "ERROR:" in log or "SCRIPT ERROR" in log:
            raise ValueError(name)
        with (folder / f"{name}.csv").open(encoding="utf8") as stream:
            rows = list(csv.DictReader(stream))
        if len(args) == 1:
            if len(rows) != 3600:
                raise ValueError(name)
            for r in rows:
                n = int(r["batch"])
                hits = (n // 4) * (3 if r["scene"] == "watch" else 2) + int(n % 4 == 2)
                if int(r["hits"]) != hits:
                    raise ValueError((name, r))
                geometry[f"{r['scene']}-{n}"].append(int(r["usec"]))
        else:
            near, far, mode = args
            active = near + (0 if mode == "sleep" else far)
            if len(rows) != 180 or "steps=180 frames=180" not in log:
                raise ValueError(name)
            for i, r in enumerate(rows):
                if [int(r[k]) for k in ("near", "far", "active", "sample")] != [near, far, active, i]:
                    raise ValueError((name, r))
                frames[f"{near}-{far}-{mode}"].append(int(r["usec"]))
    return dict(queries=summarize(geometry, 1800), frames=summarize(frames, 540))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--engine", type=Path)
    parser.add_argument("--pack", type=Path)
    parser.add_argument("--profile", action="store_true", help="Isolate costs on the unoptimized Sprint 01 pack")
    args = parser.parse_args()
    if bool(args.engine) != bool(args.pack):
        parser.error("Supply both --engine and --pack for a new run.")
    if args.engine:
        record(args.directory.resolve(), args.engine.resolve(strict=True), args.pack.resolve(strict=True), args.profile)
    print(json.dumps(report(args.directory, args.profile), indent=2))
