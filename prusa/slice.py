#!/usr/bin/env python3
"""Slice anything for the Ender-3, headless.

    ./prusa/slice.py cardbox.stl                 # normal quality
    ./prusa/slice.py cardbox.scad                # renders it first
    ./prusa/slice.py part.stl -p draft
    ./prusa/slice.py part.stl --support-material --brim-width 5
    ./prusa/slice.py a.stl b.stl                 # both, arranged on the plate
    ./prusa/slice.py pot.stl --vase              # single-wall spiral, no top

Writes <name>-<time>.gcode into the scad directory, whatever the current
directory is (-o overrides), and prints that path, and nothing else, to
stdout:

    octoprint upload "$(./prusa/slice.py cardbox.stl)"

A .scad input is rendered with OpenSCAD first. Pass -D to set variables in it,
the same as OpenSCAD's own flag:

    ./prusa/slice.py cardbox.scad -D 'part="lid"' -D 'thick=3'

Anything this script does not recognise is handed to PrusaSlicer, so every
config key works as a flag. See `prusa-slicer --help-fff` for the full list.
"""
import argparse
import glob
import os
import re
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# Everything generated lands here rather than wherever the shell happens to be,
# so a gcode file is always in the same place whoever called this.
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from gcode_util import duration_tag, find_time, fmt_time

OPENSCAD = "/Applications/OpenSCAD-2021.01.app/Contents/MacOS/OpenSCAD"
PRUSA = "/Applications/PrusaSlicer.app/Contents/MacOS/PrusaSlicer"

# Spiral vase: the whole wall is one continuous rising loop. PrusaSlicer
# refuses the mode unless the rest of the shell gets out of its way, so all of
# these go together. The bottom layers stay -- the vase still needs a floor.
# The wall ends up exactly one extrusion wide, so widen it with e.g.
# --external-perimeter-extrusion-width 0.8 if it needs to hold anything.
VASE = ["--spiral-vase=1", "--perimeters=1", "--top-solid-layers=0",
        "--fill-density=0", "--support-material=0"]


def profiles():
    return sorted(os.path.basename(p)[len("ender3-"):-len(".ini")]
                  for p in glob.glob(os.path.join(HERE, "ender3-*.ini")))


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"failed: {' '.join(cmd)}\n{r.stdout}\n{r.stderr}")
    return r


def read_stl(path):
    """-> list of (v0, v1, v2). Handles both ASCII and binary."""
    d = open(path, "rb").read()
    if d[:5] == b"solid" and b"facet" in d[:2000]:
        vs = [tuple(map(float, m.groups()))
              for m in re.finditer(rb"vertex\s+(\S+)\s+(\S+)\s+(\S+)", d)]
    else:
        n = struct.unpack("<I", d[80:84])[0]
        vs = []
        for i in range(n):
            o = 84 + i * 50 + 12
            vs += [struct.unpack("<3f", d[o + j * 12:o + j * 12 + 12]) for j in range(3)]
    return [tuple(vs[i:i + 3]) for i in range(0, len(vs), 3)]


def write_stl(path, tris):
    with open(path, "wb") as f:
        f.write(b"\0" * 80 + struct.pack("<I", len(tris)))
        for t in tris:
            f.write(struct.pack("<3f", 0, 0, 0))
            for v in t:
                f.write(struct.pack("<3f", *v))
            f.write(b"\0\0")


def merge_stls(paths, out, gap=6.0):
    """Lay the models out in a row and write one STL.

    PrusaSlicer's CLI silently drops all but one model when handed several, and
    --merge writes no file at all, so the arrangement is done here instead.
    """
    tris, x = [], 0.0
    for p in paths:
        t = read_stl(p)
        xs = [v[0] for f in t for v in f]
        ys = [v[1] for f in t for v in f]
        zs = [v[2] for f in t for v in f]
        dx, dy, dz = x - min(xs), -min(ys), -min(zs)
        tris += [tuple((v[0] + dx, v[1] + dy, v[2] + dz) for v in f) for f in t]
        x += (max(xs) - min(xs)) + gap
    write_stl(out, tris)
    return out


def render_scad(path, defines, tmpdir):
    out = os.path.join(tmpdir, os.path.basename(path)[:-5] + ".stl")
    cmd = [OPENSCAD]
    for d in defines:
        cmd += ["-D", d]
    cmd += ["-o", out, path]
    log = run(cmd).stderr
    for line in log.splitlines():
        if line.startswith("ECHO:") or "WARNING" in line:
            print("  " + line, file=sys.stderr)
    if not os.path.exists(out):
        sys.exit(f"{path} rendered nothing -- is the top-level object empty?")
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("model", nargs="+", help=".stl or .scad")
    ap.add_argument("-p", "--profile", default="normal",
                    help="quality profile: " + ", ".join(profiles()) + " (default normal)")
    ap.add_argument("-o", "--output", help="default: <name>-<time>.gcode here")
    ap.add_argument("-D", dest="defines", action="append", default=[],
                    help="OpenSCAD variable, e.g. -D 'part=\"lid\"'. Repeatable")
    ap.add_argument("--vase", action="store_true",
                    help="spiral vase mode: one single-wall spiral, no top, "
                         "no infill. One model only")
    ap.add_argument("--name", help="override the output stem")
    ap.add_argument("--no-stamp", action="store_true",
                    help="leave the duration off the filename")
    ap.add_argument("--keep-old", action="store_true",
                    help="keep earlier stamped builds of the same name")
    args, extra = ap.parse_known_args()
    extra = [a for a in extra if a != "--"]

    ini = os.path.join(HERE, f"ender3-{args.profile}.ini")
    if not os.path.exists(ini):
        sys.exit(f"no profile '{args.profile}'. Available: {', '.join(profiles())}")

    # PrusaSlicer only spiralises a single object, and merging models here
    # would hand it several islands per layer, which it also refuses.
    if args.vase and len(args.model) > 1:
        sys.exit("--vase takes one model at a time")

    tmpdir = "/tmp"
    stls = []
    for m in args.model:
        if not os.path.exists(m):
            sys.exit(f"no such file: {m}")
        stls.append(render_scad(m, args.defines, tmpdir) if m.endswith(".scad") else m)

    stem = args.name or "-".join(
        os.path.splitext(os.path.basename(m))[0] for m in args.model)
    out = args.output or os.path.join(REPO, f"{stem}.gcode")

    if len(stls) > 1:
        stls = [merge_stls(stls, os.path.join(tmpdir, f"{stem}_merged.stl"))]

    # VASE first so an explicit flag after it still wins -- PrusaSlicer takes
    # the last value it is given.
    run([PRUSA, "--export-gcode", "--load", ini, "--center", "110,110",
         "-o", out] + (VASE if args.vase else []) + extra + stls)

    if not args.no_stamp:
        with open(out) as f:
            secs = find_time(f.readlines())
        if secs is None:
            print("  no time estimate found; filename left unstamped", file=sys.stderr)
        else:
            base, ext = os.path.splitext(out)
            base = re.sub(r"-\d+H?\d*M$", "", base)
            stamped = f"{base}-{duration_tag(secs)}{ext}"
            if not args.keep_old:
                for old in glob.glob(f"{base}-*M{ext}"):
                    if os.path.abspath(old) != os.path.abspath(stamped):
                        os.remove(old)
                        print(f"  superseded {os.path.basename(old)}", file=sys.stderr)
            os.replace(out, stamped)
            out = stamped
            label = args.profile + (" vase" if args.vase else "")
            print(f"  {label}: {fmt_time(secs)}", file=sys.stderr)

    print(out)


if __name__ == "__main__":
    main()
