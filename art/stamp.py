#!/usr/bin/env python3
"""Turn a transparent icon into a two-level stamp: a raised silhouette with
its features engraved into it.

    ./art/stamp.py icon.png --name byte

Writes art/<name>_body.svg (the outline) and art/<name>_detail.svg (what gets
sunk into it), plus a preview PNG. Use with key_stamp() in keycap.scad.

This is the alternative to art/heightmap.py. A height map reproduces the whole
image as relief; a stamp keeps only the shapes, which prints more legibly at
keycap scale because every feature is a full-depth step rather than a gradient
a 0.4mm nozzle has to approximate.

FEATURE SELECTION. Two things get engraved:
  dark    luminance below --dark. Byte's eyes and mouth.
  thin    luminance above --bright, minus anything that survives a
          morphological opening. Highlights on a glossy subject are blobs and
          are dropped; line work like Byte's circuit tracery is thin and is
          kept. Without this the body's specular highlights engrave too.
Both are restricted to the silhouette eroded by --inset, which removes the
bright rim light that otherwise traces the whole outline.

Contours are traced exactly by edge cancellation, then collinear runs are
merged. The result is axis-aligned -- at 240px across a 12mm key each step is
0.05mm, far below what the nozzle resolves.
"""
import argparse
import os
import sys
from PIL import Image


def erode(m, w, h, r):
    for _ in range(r):
        out = bytearray(w * h)
        for y in range(h):
            for x in range(w):
                i = y * w + x
                if (m[i] and x and y and x < w - 1 and y < h - 1
                        and m[i - 1] and m[i + 1] and m[i - w] and m[i + w]):
                    out[i] = 1
        m = out
    return m


def dilate(m, w, h, r):
    for _ in range(r):
        out = bytearray(m)
        for y in range(h):
            for x in range(w):
                i = y * w + x
                if m[i]:
                    if x: out[i - 1] = 1
                    if x < w - 1: out[i + 1] = 1
                    if y: out[i - w] = 1
                    if y < h - 1: out[i + w] = 1
        m = out
    return m


def components(m, w, h):
    """Yield lists of pixel indices, 4-connected."""
    seen = bytearray(w * h)
    for s in range(w * h):
        if not m[s] or seen[s]:
            continue
        stack, comp = [s], []
        seen[s] = 1
        while stack:
            i = stack.pop()
            comp.append(i)
            x, y = i % w, i // w
            for nx, ny in ((x-1, y), (x+1, y), (x, y-1), (x, y+1)):
                if 0 <= nx < w and 0 <= ny < h:
                    j = ny * w + nx
                    if m[j] and not seen[j]:
                        seen[j] = 1
                        stack.append(j)
        yield comp


def depinch(m, w, h):
    """Break diagonal-only contacts.

    Two regions touching corner-to-corner give a boundary loop that visits the
    same vertex twice. Extruding that polygon is non-manifold -- CGAL reports
    Simple: no and the STL will not slice reliably. Filling one pixel of each
    checkerboard 2x2 separates them; at 240px across a 12mm key that is a
    0.05mm change.
    """
    m = bytearray(m)
    for y in range(h - 1):
        for x in range(w - 1):
            i = y * w + x
            a, b, c, d = m[i], m[i + 1], m[i + w], m[i + w + 1]
            if (a and d and not b and not c) or (b and c and not a and not d):
                m[i + 1] = 1
                m[i + w] = 1
    return m


def trace(m, w, h):
    m = depinch(m, w, h)
    """Exact boundary loops. Edges shared by two set pixels cancel out."""
    edges = {}
    for y in range(h):
        for x in range(w):
            if not m[y * w + x]:
                continue
            # counter-clockwise in image coords so outer loops share a winding
            for a, b in (((x, y), (x + 1, y)), ((x + 1, y), (x + 1, y + 1)),
                         ((x + 1, y + 1), (x, y + 1)), ((x, y + 1), (x, y))):
                if edges.pop((b, a), None) is None:
                    edges[(a, b)] = True

    adj = {}
    for a, b in edges:
        adj.setdefault(a, []).append(b)

    loops = []
    while adj:
        start = next(iter(adj))
        loop, cur = [start], start
        while True:
            nxt = adj[cur].pop()
            if not adj[cur]:
                del adj[cur]
            if nxt == start:
                break
            loop.append(nxt)
            cur = nxt
        if len(loop) > 3:
            loops.append(loop)

    out = []
    for loop in loops:                      # merge collinear runs
        simp = []
        for i, p in enumerate(loop):
            a, b = loop[i - 1], loop[(i + 1) % len(loop)]
            if (a[0] - p[0]) * (b[1] - p[1]) != (a[1] - p[1]) * (b[0] - p[0]):
                simp.append(p)
        if len(simp) > 2:
            out.append(simp)
    return out


def write_svg(path, loops, w, h):
    d = " ".join("M " + " L ".join(f"{x},{y}" for x, y in lp) + " Z" for lp in loops)
    with open(path, "w") as f:
        f.write(f'<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
                f'viewBox="0 0 {w} {h}">\n'
                f'  <path fill-rule="evenodd" d="{d}"/>\n</svg>\n')
    return sum(len(lp) for lp in loops)


def main():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("image")
    p.add_argument("--name", required=True, help="output basename")
    p.add_argument("--outdir", default=os.path.dirname(os.path.abspath(__file__)))
    p.add_argument("--size", type=int, default=240)
    p.add_argument("--alpha-threshold", type=int, default=128)
    p.add_argument("--dark", type=float, default=0.18, help="engrave below this luminance")
    p.add_argument("--bright", type=float, default=0.72, help="line work above this luminance")
    p.add_argument("--blob", type=int, default=3,
                   help="opening radius; bright features thicker than 2x this "
                        "are treated as highlights and dropped")
    p.add_argument("--inset", type=int, default=3,
                   help="erode the silhouette this much before looking for "
                        "features, to drop the rim light")
    p.add_argument("--halo", type=int, default=4,
                   help="grow the rejected highlight blobs by this much before "
                        "subtracting them. Their edges are ragged and thin, so "
                        "without this the fringe survives as speckle")
    p.add_argument("--fill", type=int, default=60,
                   help="fill enclosed gaps smaller than this many pixels, so "
                        "the glint inside an engraved eye does not read as noise")
    p.add_argument("--despeckle", type=int, default=12,
                   help="drop engraved components smaller than this many pixels")
    p.add_argument("--grow", type=int, default=0,
                   help="widen strokes by this many pixels per side. PREFER "
                        "key_stamp(grow=...) instead, which does it in mm on "
                        "the vector outline: growing in pixel space pushes "
                        "staircase boundaries into each other and the stamp "
                        "comes out non-manifold. Kept only for masks that need "
                        "it before component filtering")
    p.add_argument("--drop-at", metavar="X,Y", action="append", default=[],
                   help="remove the whole engraved shape containing this pixel. "
                        "Repeatable. Aim it with --list. Prefer this to "
                        "--exclude: a rectangle cannot always separate two "
                        "features whose bounding boxes overlap, and on Byte the "
                        "glossy patch overlaps his right eye")
    p.add_argument("--exclude", metavar="X0,Y0,X1,Y1", action="append", default=[],
                   help="drop all features inside this box, in output pixels "
                        "(the preview PNG is the coordinate frame). Repeatable. "
                        "Use for a highlight that no automatic measure can "
                        "separate from real features -- on Byte the glossy "
                        "patch beside the circuit reads as dark after "
                        "downsampling and lands in the same mask as his eyes")
    p.add_argument("--thin-box", metavar="X0,Y0,X1,Y1",
                   help="only look for line work inside this box, in output "
                        "pixels (the preview PNG is the coordinate frame). "
                        "Use when a glossy highlight is indistinguishable from "
                        "line work by any automatic measure -- which is the "
                        "normal case, so reach for this early")
    p.add_argument("--density", type=float, default=1.0,
                   help="reject a bright component filling more than this "
                        "fraction of its bounding box. Off by default: it also "
                        "rejects compact line work like a thick stem")
    p.add_argument("--report-width", type=float, default=12.0, metavar="MM",
                   help="printed size, used only to report stroke widths in mm")
    p.add_argument("--list", action="store_true",
                   help="print each engraved component's bounding box, so an "
                        "--exclude can be aimed precisely instead of guessed")
    p.add_argument("--clip-bottom", type=int, default=0, metavar="PX",
                   help="trim this many rows off the bottom of the silhouette, "
                        "in output pixels. For cutting a subject off its base "
                        "-- Byte's melt puddle -- leaving a flat bottom edge")
    p.add_argument("--largest-only", action="store_true",
                   help="keep only the biggest connected piece of the "
                        "silhouette, dropping loose satellites -- Byte's "
                        "floating droplets. Applied before cropping, so the "
                        "subject still fills the frame afterwards")
    p.add_argument("--no-dark", action="store_true")
    p.add_argument("--no-thin", action="store_true")
    args = p.parse_args()

    im = Image.open(args.image).convert("RGBA")
    if im.split()[-1].getextrema()[0] == 255:
        sys.exit("error: image has no transparency, so there is no silhouette")

    mask_im = im.split()[-1].point(lambda v: 255 if v >= args.alpha_threshold else 0)

    if args.largest_only:
        # Locate the main piece on a small proxy -- component labelling a
        # 1024px image in pure Python is far too slow -- then map its box back
        # to full resolution so the crop already excludes the satellites and
        # the subject still fills the frame.
        pw = 256
        sc = mask_im.width / pw
        ph = max(1, int(round(mask_im.height / sc)))
        small = mask_im.resize((pw, ph), Image.NEAREST)
        sm = bytearray(1 if v else 0 for v in small.getdata())
        comps = list(components(sm, pw, ph))
        if not comps:
            sys.exit("error: nothing above the alpha threshold")
        main = max(comps, key=len)
        xs = [i % pw for i in main]
        ys = [i // pw for i in main]
        box = (int(min(xs) * sc), int(min(ys) * sc),
               int((max(xs) + 1) * sc), int((max(ys) + 1) * sc))
    else:
        box = mask_im.getbbox()

    im = im.crop(box)
    im.thumbnail((args.size, args.size), Image.LANCZOS)
    w, h = im.size
    px = list(im.convert("RGBA").getdata())

    body = bytearray(1 if q[3] >= args.alpha_threshold else 0 for q in px)

    if args.clip_bottom:
        for y in range(max(0, h - args.clip_bottom), h):
            for x in range(w):
                body[y * w + x] = 0

    if args.largest_only:
        # Again at working resolution, to clear any satellite that survived
        # inside the crop box.
        comps = list(components(body, w, h))
        if comps:
            keep = set(max(comps, key=len))
            loose = len(comps) - 1
            for i in range(w * h):
                if i not in keep:
                    body[i] = 0
            if loose:
                print(f"  --largest-only dropped {loose} loose piece(s)")
    lum = [(0.299 * r + 0.587 * g + 0.114 * b) / 255.0 for r, g, b, _ in px]
    inner = erode(body, w, h, args.inset)

    detail = bytearray(w * h)
    if not args.no_dark:
        for i in range(w * h):
            if inner[i] and lum[i] < args.dark:
                detail[i] = 1

    rejected = 0
    if not args.no_thin:
        bx = [int(v) for v in args.thin_box.split(",")] if args.thin_box else None
        bright = bytearray(w * h)
        for i in range(w * h):
            if not (inner[i] and lum[i] > args.bright):
                continue
            if bx and not (bx[0] <= i % w <= bx[2] and bx[1] <= i // w <= bx[3]):
                continue
            bright[i] = 1
        opened = dilate(erode(bright, w, h, args.blob), w, h, args.blob)
        if args.halo:
            opened = dilate(opened, w, h, args.halo)
        thin = bytearray(1 if (bright[i] and not opened[i]) else 0
                         for i in range(w * h))

        # What is left is line work plus whatever fringe survived. Line work
        # threads across a wide bounding box while filling little of it; a
        # sparkle patch fills its box densely. Size cannot separate them --
        # the patch is bigger than the mouth.
        for comp in components(thin, w, h):
            xs = [i % w for i in comp]
            ys = [i // w for i in comp]
            box = (max(xs) - min(xs) + 1) * (max(ys) - min(ys) + 1)
            if len(comp) / box > args.density:
                rejected += 1
                continue
            for i in comp:
                detail[i] = 1

    for spec in args.drop_at:
        x, y = (int(v) for v in spec.split(","))
        seed = y * w + x
        if not detail[seed]:
            sys.exit(f"error: --drop-at {spec} is not on an engraved shape")
        for comp in components(detail, w, h):
            if seed in comp:
                for i in comp:
                    detail[i] = 0
                break

    for spec in args.exclude:
        x0, y0, x1, y1 = (int(v) for v in spec.split(","))
        for y in range(max(0, y0), min(h, y1 + 1)):
            for x in range(max(0, x0), min(w, x1 + 1)):
                detail[y * w + x] = 0

    # Despeckle BEFORE filling. A glossy subject's sparkle is many small
    # components; filling first would merge them into one solid blob that then
    # looks deliberate. Line work like the circuit survives because it is a
    # single large connected network.
    dropped = 0
    for comp in list(components(detail, w, h)):
        if len(comp) < args.despeckle:
            dropped += 1
            for i in comp:
                detail[i] = 0

    if args.fill:
        holes = bytearray(0 if detail[i] else 1 for i in range(w * h))
        for comp in list(components(holes, w, h)):
            if len(comp) >= args.fill:
                continue
            if any(i % w in (0, w - 1) or i // w in (0, h - 1) for i in comp):
                continue                      # open to the outside, not a gap
            for i in comp:
                detail[i] = 1

    if args.grow:
        detail = dilate(detail, w, h, args.grow)
        # Clip to the silhouette eroded by one pixel, not to the silhouette
        # itself. Clipping flush would leave the engraving's wall exactly on
        # the body's wall, and key_stamp() differences one from the other --
        # coincident faces there make the result non-manifold.
        keep = erode(body, w, h, 1)
        for i in range(w * h):
            if not keep[i]:
                detail[i] = 0

    if args.list:
        print("  engraved components (x0,y0 - x1,y1  area):")
        for comp in sorted(components(detail, w, h), key=len, reverse=True):
            xs = [i % w for i in comp]; ys = [i // w for i in comp]
            print(f"    {min(xs):3},{min(ys):3} - {max(xs):3},{max(ys):3}"
                  f"   {len(comp):5} px")

    os.makedirs(args.outdir, exist_ok=True)
    bp = os.path.join(args.outdir, f"{args.name}_body.svg")
    dp = os.path.join(args.outdir, f"{args.name}_detail.svg")
    nb = write_svg(bp, trace(body, w, h), w, h)
    nd = write_svg(dp, trace(detail, w, h), w, h)

    prev = Image.new("RGB", (w, h), (24, 26, 30))
    prev.putdata([(70, 130, 200) if body[i] else (24, 26, 30) for i in range(w * h)])
    prev.putdata([(240, 240, 240) if detail[i] else prev.getdata()[i]
                  for i in range(w * h)])
    pv = os.path.join(args.outdir, f"{args.name}_preview.png")
    prev.resize((w * 2, h * 2), Image.NEAREST).save(pv)

    mm = None
    if args.report_width:
        mm = args.report_width / w
        d, cur, step = [0] * (w * h), bytearray(detail), 0
        while any(cur) and step < 40:
            step += 1
            nxt = erode(cur, w, h, 1)
            for i in range(w * h):
                if cur[i] and not nxt[i]:
                    d[i] = step
            cur = nxt
        vals = sorted(v for v in d if v)
        if vals:
            q = lambda t: 2 * vals[int(len(vals) * t)] * mm
            print(f"  engraved stroke width at {args.report_width}mm: "
                  f"p10 {q(0.1):.2f}  median {q(0.5):.2f}  p90 {q(0.9):.2f} mm")
            print(f"    a groove under one extrusion width (~0.42mm on a 0.4 "
                  f"nozzle) will not cut cleanly at any speed")

    print(f"  {w}x{h}  body {nb} pts -> {os.path.basename(bp)}")
    print(f"          detail {nd} pts -> {os.path.basename(dp)}"
          f"  ({dropped} specks, {rejected} dense blobs dropped)")
    print(f"  preview -> {os.path.basename(pv)}")
    print(f'  use: key_stamp("art/{args.name}_body.svg", '
          f'"art/{args.name}_detail.svg", px = [{w}, {h}], '
          f"size = 12, height = 1.2, depth = 0.5);")


if __name__ == "__main__":
    main()
