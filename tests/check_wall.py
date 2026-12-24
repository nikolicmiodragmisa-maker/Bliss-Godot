"""Compare Sight 07 traces and the projection of the wall onto paired frames.

Usage: python tests/check_wall.py <evidence directory>
Requires NumPy and Pillow. The folder names follow docs/Sight07.md.
"""
import csv
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def screen():
    # Orthographic camera in watch.tscn. Pixel centres on the decal at y=0.001.
    scale = 1280 / 20.8
    pitch = math.radians(56)
    x = 7.8 + (np.arange(1280) + 0.5 - 640) / scale
    z = 12.18386 - (17.35 - 0.001) / math.tan(pitch)
    z = z + (np.arange(720)[:, None] + 0.5 - 360) / (scale * math.sin(pitch))
    # Leave 4 cm around both edges for MSAA and the smoothed outline.
    depth = 15.65 - x
    high = -2.65 - depth * 0.15 / 5.37
    low = -2.65 + depth * 2.35 / 5.37
    shadow = (x < 9.68) & (z > high + 0.04) & (z < low - 0.04)
    north = (x > 6.4) & (x < 6.8) & (z > -3.8) & (z < -3.5)
    south = (x > 6.4) & (x < 6.8) & (z > 2.36) & (z < 2.66)
    return shadow, north, south, x, z


def measure(root, side, timing, masks):
    # A solid fill has no gaps in the old builds. Sight 09 must leave
    # transparent gaps while colouring the concentric bands.
    arcs = (root / "exposure" / "arcs.png").is_file()

    def lit(region):
        coverage = diff[region].mean()
        if not arcs:
            return coverage > 0.95
        radius = np.hypot(15.65 - x, -2.65 - z)
        phase = np.abs(np.mod((radius - 7.5) / (7.5 / 19), 1.0) - 0.5)
        band = region & (phase < 0.065)
        gap = region & (phase > 0.24)
        return (0.1 < coverage < 0.55 and band.any() and gap.any()
                and diff[band].mean() > 0.95 and not diff[gap].any())
    case = f"{side}-{timing}"

    def folder(mode, prefix="b", fps=60):
        return root / f"{prefix}-{case}-{mode}-{fps}"

    def rows(mode):
        with (folder(mode) / "route.csv").open(encoding="utf-8") as stream:
            data = list(csv.DictReader(stream))
        require([int(r["tick"]) for r in data] == list(range(1, 1001)), (case, mode))
        return data

    a, b, control = map(rows, ("visible", "stop", "open"))
    trace = (folder("visible") / "route.csv").read_bytes()
    variants = [folder("hidden"), folder("absent"), folder("visible", "gpu"), folder("hidden", "gpu")]
    if timing == "late":
        variants.append(folder("visible", "gpu", 120))
    for path in variants:
        require((path / "route.csv").read_bytes() == trace, path.name)
    for r, ref in zip(a, control):
        require(all(r[k] == ref[k] for k in ("x", "z", "low", "order")), (case, r["tick"], "orders"))
    loss = 529 if timing == "early" else 664
    require(a[:loss - 1] == control[:loss - 1], (case, "early divergence"))
    require(a[loss - 2]["state"] == ("1" if timing == "early" else "2"), (case, "before"))
    require(a[loss - 1]["state"] == "3", (case, "no decay"))
    for i in range(loss - 1, 770):
        require(a[i]["covered"] == b[i]["covered"] == "1", (case, i + 1, "cover"))
        require(control[i]["state"] in ("1", "2"), (case, i + 1, "open control"))
        for k in ("axis_x", "axis_z", "body", "linger", "state", "front"):
            require(a[i][k] == b[i][k], (case, i + 1, k))
    separation = abs(float(a[769]["z"]) - float(b[769]["z"]))
    require(separation > 1.6, (case, "insufficient separation"))

    shadow, north, south, x, z = masks
    marks = [9, 460, 485, 620, loss + 2, 735, 930]
    changed = {}
    for tick in marks:
        name = f"{tick:04}.png"
        frames = []
        for mode in ("visible", "hidden"):
            with Image.open(folder(mode, "gpu") / name) as img:
                require(img.size == (1280, 720), name)
                frames.append(np.asarray(img.convert("RGB")))
        diff = np.any(frames[0] != frames[1], axis=2)
        leaks = int(diff[shadow].sum())
        changed[tick] = int(diff.sum())
        require(leaks == 0 and changed[tick] > 1000, (case, name, leaks, changed[tick]))
        if tick == 9:
            require(lit(north) and lit(south), (case, "initial openings"))
        if tick == 620 and timing == "late":
            region = north if side == "north" else south
            require(lit(region), (case, "missing red cone"))
    return dict(case=case, loss=loss, paired_ticks=771 - loss, separation_m=round(separation, 6),
                matching_runs=1 + len(variants), clear_changes=changed, shadow_pixels=int(shadow.sum()),
                pairs=len(marks), leaks=0)


if __name__ == "__main__":
    base = Path(sys.argv[1])
    masks = screen()
    results = [measure(base, side, timing, masks) for side in ("north", "south") for timing in ("early", "late")]
    print(json.dumps(results, indent=2))
