#!/usr/bin/env python3
"""Render, slice and splice a keycap in one command.

    ./prusa/build_key.py esc                    # key name from the keys table
    ./prusa/build_key.py terminal calendar      # several on one plate

    ./prusa/build_key.py esc --brim-width 4      # extra flags go to both slices

The key name comes from the `keys` table in reddragon_keys.scad. Renders its
two halves, slices each with its own profile, and splices them into a single
G-code printed coarse at the bottom and fine at the top, with a filament
change where the raised artwork starts.
"""
import argparse, glob, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gcode_util import duration_tag, find_time, fmt_time, PAUSE_STYLES
REPO = os.path.dirname(HERE)
OPENSCAD = "/Applications/OpenSCAD-2021.01.app/Contents/MacOS/OpenSCAD"
PRUSA = "/Applications/PrusaSlicer.app/Contents/MacOS/PrusaSlicer"
SCAD = os.path.join(REPO, "reddragon_keys.scad")


def run(cmd, **kw):
    r = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if r.returncode:
        sys.exit(f"failed: {' '.join(cmd)}\n{r.stdout}\n{r.stderr}")
    return r


def scad(keys, part, out):
    """One key renders `part`; several render the plate equivalent."""
    d = ([f'key="{keys[0]}"'] if len(keys) == 1
         else ['plate_keys=[' + ",".join(f'"{k}"' for k in keys) + "]"])
    args = []
    for expr in d + [f'part="{part}"']:
        args += ["-D", expr]
    return run([OPENSCAD] + args + ["-o", out, SCAD]).stderr


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("key", nargs="+",
                    help="one or more key names from the `keys` table in "
                         + os.path.basename(SCAD) + ". Several are laid out on "
                         "a shared plate and sliced as one print.")
    ap.add_argument("-o", "--output")
    ap.add_argument("--keep", action="store_true", help="keep intermediate files")
    ap.add_argument("--pause", choices=PAUSE_STYLES, default="none",
                    help="how to pause for the filament change (default m0, which "
                         "needs no special firmware; m600 is silently ignored "
                         "on stock Creality firmware)")
    ap.add_argument("--no-stamp", action="store_true",
                    help="do not append the -1H26M duration tag to the filename")
    ap.add_argument("--keep-old", action="store_true",
                    help="keep earlier stamped builds of this key instead of "
                         "superseding them")
    args, extra = ap.parse_known_args()
    # anything argparse did not claim goes to both slices, e.g. --brim-width 4
    args.slicer_args = [a for a in extra if a != "--"]

    stem = "keycap-" + "-".join(args.key)
    out = args.output or os.path.join(REPO, f"{stem}.gcode")
    tmp = [f"/tmp/{stem}_{s}" for s in
           ("lower.stl", "upper.stl", "lower.gcode", "upper.gcode")]
    lo_stl, up_stl, lo_gco, up_gco = tmp

    # The plan echo carries the split height and the legend height, so the
    # numbers come from the model rather than being repeated here.
    lower, upper = ("lower", "upper") if len(args.key) == 1 else ("plate_lower", "plate_upper")
    log = scad(args.key, lower, lo_stl)
    scad(args.key, upper, up_stl)

    m = re.search(r"split at ([\d.]+)mm", log)
    if not m:
        sys.exit("could not read the split height from OpenSCAD's plan echo")
    split = float(m.group(1))
    m = re.search(r"colour change at Z([\d.]+)", log)
    legend_z = float(m.group(1)) if m else None

    for stl, ini, gco in ((lo_stl, "keycap-fast.ini", lo_gco),
                          (up_stl, "keycap-upper.ini", up_gco)):
        run([PRUSA, "--export-gcode", "--load", os.path.join(HERE, ini),
             "-o", gco, stl] + args.slicer_args)

    cmd = [sys.executable, os.path.join(HERE, "splice.py"), lo_gco, up_gco,
           "--shift", str(split), "-o", out, "--pause", args.pause]
    if legend_z:
        cmd += ["--change-at-z", str(legend_z)]
    print(run(cmd).stdout, end="", file=sys.stderr)

    if not args.keep:
        for f in tmp:
            os.path.exists(f) and os.remove(f)

    # Stamp the estimate into the filename, matching the existing convention
    # (car_extra_cupholder-1H26M.gcode). OctoPrint's own ETA is derived from
    # layer count rather than feedrates, so it reads badly on a split print.
    if not args.no_stamp:
        with open(out) as f:
            secs = find_time(f.readlines())
        if secs is None:
            print("  warning: no time estimate found; filename left unstamped",
                  file=sys.stderr)
        else:
            base, ext = os.path.splitext(out)
            base = re.sub(r"-\d+H?\d*M$", "", base)   # replace any existing tag
            stamped = f"{base}-{duration_tag(secs)}{ext}"

            # A re-run at a different speed lands on a different filename, so
            # without this every build leaves its predecessor behind.
            if not args.keep_old:
                for old in glob.glob(f"{base}-*M{ext}"):
                    if os.path.abspath(old) != os.path.abspath(stamped):
                        os.remove(old)
                        print(f"  superseded {os.path.basename(old)}",
                              file=sys.stderr)

            os.replace(out, stamped)
            out = stamped

    print(f"  split at {split}mm, colour change above Z{legend_z}, "
          f"pause={args.pause}", file=sys.stderr)

    # stdout is the path and nothing else, so the caller can use it directly:
    #   octoprint upload "$(./prusa/build_key.py byte)"
    print(out)


if __name__ == "__main__":
    main()
