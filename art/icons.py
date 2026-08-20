#!/usr/bin/env python3
"""Generate hand-authored stamp artwork for keycaps.

    ./art/icons.py

Writes <name>_body.svg and <name>_detail.svg for each icon, in the same form
art/stamp.py produces, so key_stamp() consumes them unchanged.

Drawn rather than traced from an image, which means every engraved stroke can
be sized above the extrusion width up front instead of being discovered too
thin after a print. At the size below, one SVG unit is ~0.046mm, so nothing
engraved is under MIN_UNITS.

Rounded corners are emitted as line segments, not arcs -- OpenSCAD's SVG
import is reliable with polygons and this removes any doubt about arc support.
"""
import math
import os

VIEW = (240, 200)      # every icon shares this frame
SIZE_MM = 11.0         # what key_stamp() will scale the width to
MM_PER_UNIT = SIZE_MM / VIEW[0]
MIN_UNITS = 0.45 / MM_PER_UNIT      # one extrusion width, in SVG units
HERE = os.path.dirname(os.path.abspath(__file__))


def rrect(x0, y0, x1, y1, r, seg=6):
    """Rounded rectangle as a closed clockwise point list."""
    r = min(r, (x1 - x0) / 2, (y1 - y0) / 2)
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0),
                       (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(seg + 1):
            a = math.radians(a0 + 90 * i / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def arc(cx, cy, r, a0, a1, seg=6):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / seg)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / seg)))
            for i in range(seg + 1)]


def rrect_tabs(x0, y0, x1, y1, r, tabs, tab_top, tr, seg=6):
    """Rounded rect with tabs rising from its top edge, as ONE outline.

    Emitting the tabs as separate overlapping subpaths seems fine in SVG, but
    OpenSCAD extrudes the overlap into a self-intersecting mesh and CGAL then
    reports "mesh is not closed". Walking a single continuous boundary avoids
    the question entirely.
    """
    pts = arc(x0 + r, y0 + r, r, 180, 270, seg)
    for tx0, tx1 in tabs:
        pts += [(tx0, y0), (tx0, tab_top + tr)]
        pts += arc(tx0 + tr, tab_top + tr, tr, 180, 270, seg)
        pts += arc(tx1 - tr, tab_top + tr, tr, 270, 360, seg)
        pts += [(tx1, tab_top + tr), (tx1, y0)]
    pts += arc(x1 - r, y0 + r, r, 270, 360, seg)
    pts += arc(x1 - r, y1 - r, r, 0, 90, seg)
    pts += arc(x0 + r, y1 - r, r, 90, 180, seg)
    return pts


def circle(cx, cy, r, seg=20):
    return [(cx + r * math.cos(2 * math.pi * i / seg),
             cy + r * math.sin(2 * math.pi * i / seg)) for i in range(seg)]


def write(name, kind, shapes):
    d = " ".join("M " + " L ".join(f"{x:.2f},{y:.2f}" for x, y in s) + " Z"
                 for s in shapes)
    p = os.path.join(HERE, f"{name}_{kind}.svg")
    with open(p, "w") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<svg xmlns="http://www.w3.org/2000/svg" '
                f'width="{VIEW[0]}" height="{VIEW[1]}" '
                f'viewBox="0 0 {VIEW[0]} {VIEW[1]}">\n'
                f'  <path fill-rule="nonzero" d="{d}"/>\n</svg>\n')
    return p


def check(name, shapes):
    """Warn about anything too fine to survive a 0.4mm nozzle."""
    for s in shapes:
        xs = [p[0] for p in s]; ys = [p[1] for p in s]
        w, h = max(xs) - min(xs), max(ys) - min(ys)
        if min(w, h) < MIN_UNITS:
            print(f"  WARNING {name}: a shape is {min(w,h)*MM_PER_UNIT:.2f}mm "
                  f"across, under the {0.45}mm extrusion width")


# --- terminal --------------------------------------------------------------
# Just the prompt: a caret and a cursor bar. The window chrome (dots, title
# rule) crowded a 11mm face and read as clutter rather than as a terminal.
term_body = [rrect(12, 26, 228, 178, 20)]
term_detail = [
    [(52, 64), (106, 102), (52, 140)],      # caret
    rrect(120, 122, 196, 140, 8),           # cursor bar, on the caret's baseline
]

# --- calendar --------------------------------------------------------------
# Shaped after ti-fa-calendar: two binding tabs, a SOLID header band rather
# than a thin rule, and a grid of date marks below it.
cal_body = [rrect_tabs(14, 40, 226, 182, 14,
                       tabs=[(56, 84), (156, 184)], tab_top=12, tr=13)]
cal_detail = [rrect(14, 58, 226, 102, 4)]   # header band; edge_gap trims it in
for y in (118, 150):                        # date marks
    for x in (34, 84, 134, 184):
        cal_detail.append(rrect(x, y, x + 26, y + 22, 5))

if __name__ == "__main__":
    for name, body, detail in (("terminal", term_body, term_detail),
                               ("calendar", cal_body, cal_detail)):
        check(name, detail)
        write(name, "body", body)
        write(name, "detail", detail)
        print(f"  {name}: body {len(body)} shape(s), detail {len(detail)} shape(s)")
        print(f'    key_stamp("art/{name}_body.svg", "art/{name}_detail.svg",')
        print(f'              px = [{VIEW[0]}, {VIEW[1]}], size = {SIZE_MM}, '
              f"height = 1.2, depth = 0.5);")
