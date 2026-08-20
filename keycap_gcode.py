#!/usr/bin/env python3
"""Insert speed changes and filament swaps into sliced gcode at given layers.

Slicer-agnostic post-processor. Lets a single "full quality" slice be turned
into a fast-body / slow-top print with a colour change, without opening a GUI.

    ./keycap_gcode.py key.gcode --slow-at 39 --speed 40 --change-at 45

Layer numbers are the slicer's own zero-based layer index -- the same numbers
keycap.scad echoes, and the same ones Cura's ChangeAtZ / FilamentChange take.
Nothing is written unless every requested layer was found.

The pause defaults to --pause m0, which writes its own park/retract/resume
moves and works on any Marlin with a display. --pause m600 is available but
stock Creality firmware ignores it silently and prints straight through.
"""

import argparse
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "prusa"))
from gcode_util import (pause_block, extrusion_mode, PAUSE_STYLES,
                        PAUSE_HELP)

# Cura writes ";LAYER:n". PrusaSlicer/Orca write ";LAYER_CHANGE" then ";Z:h",
# and also ";AFTER_LAYER_CHANGE". Count LAYER_CHANGE markers to get an index.
CURA_LAYER = re.compile(r"^;LAYER:(-?\d+)\s*$")
PRUSA_LAYER = re.compile(r"^;LAYER_CHANGE\s*$")


def find_layer_starts(lines):
    """Return {layer_index: line_number} and which marker style was found."""
    cura = {}
    for i, line in enumerate(lines):
        m = CURA_LAYER.match(line)
        if m:
            cura.setdefault(int(m.group(1)), i)
    if cura:
        return cura, "cura"

    prusa, n = {}, 0
    for i, line in enumerate(lines):
        if PRUSA_LAYER.match(line):
            prusa.setdefault(n, i)
            n += 1
    if prusa:
        return prusa, "prusa"

    return {}, None


def main():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("gcode")
    p.add_argument("-o", "--output", help="default: overwrite in place")
    p.add_argument("--slow-at", type=int, metavar="LAYER",
                   help="layer to drop speed at")
    p.add_argument("--speed", type=int, default=40, metavar="PCT",
                   help="feedrate percentage for --slow-at (default 40)")
    p.add_argument("--fan", type=int, metavar="PCT",
                   help="also set fan %% at --slow-at")
    p.add_argument("--change-at", type=int, metavar="LAYER",
                   help="layer to pause for a filament change at")
    p.add_argument("--pause", choices=PAUSE_STYLES, default="none",
                   help="how to pause. " + PAUSE_HELP.replace("%", "%%"))
    p.add_argument("-n", "--dry-run", action="store_true")
    args = p.parse_args()

    if args.slow_at is None and args.change_at is None:
        p.error("nothing to do -- pass --slow-at and/or --change-at")

    with open(args.gcode) as f:
        lines = f.readlines()

    starts, style = find_layer_starts(lines)
    if not starts:
        sys.exit("error: no layer markers found -- is this sliced gcode?")

    # Build insertions first so a bad layer number aborts before any writing.
    inserts = {}
    if args.slow_at is not None:
        block = [f"; keycap_gcode: slow to {args.speed}% at layer {args.slow_at}\n",
                 f"M220 S{args.speed}\n"]
        if args.fan is not None:
            block.append(f"M106 S{round(args.fan * 255 / 100)}\n")
        inserts[args.slow_at] = block
    if args.change_at is not None:
        mode = extrusion_mode(lines[:starts[args.change_at]]) \
            if args.change_at in starts else "absolute"
        inserts.setdefault(args.change_at, []).extend(pause_block(
            args.pause, mode=mode,
            note=f"keycap_gcode: filament change at layer {args.change_at} "
                 f"(style={args.pause})"))

    missing = sorted(n for n in inserts if n not in starts)
    if missing:
        sys.exit(f"error: layer(s) {missing} not in this file "
                 f"(it has {min(starts)}-{max(starts)})")

    # Insert from the bottom up so earlier line numbers stay valid.
    for layer in sorted(inserts, reverse=True):
        at = starts[layer]
        lines[at:at] = inserts[layer]

    print(f"{args.gcode}: {style} markers, layers {min(starts)}-{max(starts)}")
    for layer in sorted(inserts):
        what = "".join(inserts[layer]).strip().replace("\n", " | ")
        print(f"  before layer {layer}: {what}")

    if args.dry_run:
        print("dry run -- nothing written")
        return

    out = args.output or args.gcode
    with open(out, "w") as f:
        f.writelines(lines)
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
