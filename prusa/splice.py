#!/usr/bin/env python3
"""Splice two PrusaSlicer G-code files into one print at two layer heights.

The lower half is sliced normally. The upper half is sliced as a standalone
object sitting on the bed, then shifted back up by the split height and
appended. Only works because the profiles use relative E (M83) -- with
absolute E the extruder positions of the two files would not agree.

    ./splice.py lower.gcode upper.gcode --shift 8.4 -o key.gcode

Z is rewritten only between the first layer and the end-G-code block, so the
end G-code's relative moves (G91 ... G1 Z10) are left alone.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gcode_util import (TIME_RE, find_time, fmt_time, pause_block,
                        PAUSE_STYLES, PAUSE_HELP)

CUSTOM = ";TYPE:Custom"
LAYER = ";LAYER_CHANGE"
Z_COMMENT = re.compile(r"^;Z:([\d.]+)\s*$")
# Z in a G0/G1 move. PrusaSlicer writes forms like "Z.2" and "Z8.68".
Z_MOVE = re.compile(r"^(G[01] .*?)Z(-?[\d.]+)(.*)$")


def split_sections(lines, name):
    """-> (index of first ;LAYER_CHANGE, index of the end-gcode ;TYPE:Custom)"""
    firsts = [i for i, l in enumerate(lines) if l.startswith(LAYER)]
    customs = [i for i, l in enumerate(lines) if l.startswith(CUSTOM)]
    if not firsts:
        sys.exit(f"error: {name} has no {LAYER} markers -- is it sliced gcode?")
    if len(customs) < 2:
        sys.exit(f"error: {name} has {len(customs)} {CUSTOM} blocks, expected 2 "
                 "(start and end gcode)")
    return firsts[0], customs[-1]


def shift_z(lines, dz):
    out = []
    for l in lines:
        m = Z_COMMENT.match(l)
        if m:
            out.append(f";Z:{round(float(m.group(1)) + dz, 5)}\n")
            continue
        m = Z_MOVE.match(l)
        if m:
            head, z, tail = m.groups()
            out.append(f"{head}Z{round(float(z) + dz, 5)}{tail}\n")
            continue
        out.append(l)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("lower")
    p.add_argument("upper")
    p.add_argument("--shift", type=float, required=True,
                   help="split height in mm -- the upper half is raised by this")
    p.add_argument("-o", "--output", required=True)
    p.add_argument("--change-at-z", type=float, metavar="Z",
                   help="pause for a filament change before the first layer above this height")
    p.add_argument("--pause", choices=PAUSE_STYLES, default="none",
                   help="how to pause. " + PAUSE_HELP.replace("%", "%%"))
    args = p.parse_args()

    lo = open(args.lower).readlines()
    up = open(args.upper).readlines()

    lo_first, lo_end = split_sections(lo, args.lower)
    up_first, up_end = split_sections(up, args.upper)

    if "M83" not in "".join(lo[:lo_first]):
        sys.exit("error: lower half is not in relative E mode (no M83) -- "
                 "set use_relative_e_distances = 1")

    lo_top = max(float(m.group(1)) for l in lo[lo_first:lo_end]
                 if (m := Z_COMMENT.match(l)))
    if abs(lo_top - args.shift) > 1e-6:
        sys.exit(f"error: lower half ends at Z={lo_top} but --shift is {args.shift}. "
                 "The halves would not meet; make the split land on the coarse "
                 "layer grid.")

    body = shift_z(up[up_first:up_end], args.shift)

    # Colour change, located by height rather than layer index so it survives
    # any change to either layer height.
    if args.change_at_z is not None and args.pause != "none":
        for i, l in enumerate(body):
            m = Z_COMMENT.match(l)
            if m and float(m.group(1)) > args.change_at_z + 1e-6:
                start = i - 1 if i and body[i - 1].startswith(LAYER) else i
                body[start:start] = pause_block(
                    args.pause,
                    note=f"splice: filament change above Z{args.change_at_z} "
                         f"(style={args.pause})")
                break
        else:
            sys.exit(f"error: no layer above Z={args.change_at_z} in the upper half")

    tail = up[up_end:]

    # The surviving footer is the upper half's, so its time estimate describes
    # only the fine section. Replace it with the sum, or the printer's ETA is
    # wrong by the entire fast section.
    t_lo, t_up = find_time(lo), find_time(up)
    total = None
    if t_lo is not None and t_up is not None:
        total = t_lo + t_up
        tail = [TIME_RE.sub(f"; estimated printing time (normal mode) = {fmt_time(total)}",
                         l.rstrip("\n")) + "\n" if TIME_RE.match(l.rstrip("\n")) else l
                for l in tail]

    out = (lo[:lo_end]
           + [f"; splice: upper half from {args.upper}, raised {args.shift}mm\n"]
           + body
           + tail)

    with open(args.output, "w") as f:
        f.writelines(out)

    n_lo = sum(1 for l in lo[lo_first:lo_end] if l.startswith(LAYER))
    n_up = sum(1 for l in body if l.startswith(LAYER))
    print(f"wrote {args.output}")
    print(f"  lower: {n_lo} layers to Z{lo_top}")
    print(f"  upper: {n_up} layers, raised to Z{args.shift}-"
          f"{round(max(float(m.group(1)) for l in body if (m := Z_COMMENT.match(l))), 3)}")
    if total is not None:
        print(f"  time:  {fmt_time(t_lo)} fast + {fmt_time(t_up)} fine = {fmt_time(total)}")
    else:
        print("  warning: could not read both time estimates; footer ETA left as-is")

    if args.pause == "none":
        print("  pause: none -- single colour")
    elif args.change_at_z is not None:
        print(f"  pause: {args.pause} before the first layer above Z{args.change_at_z}")


if __name__ == "__main__":
    main()
