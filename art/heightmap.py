#!/usr/bin/env python3
"""Turn an RGBA icon into a height map for OpenSCAD's surface().

    ./art/heightmap.py byte.png -o byte_height.png

Straight luminance makes a bad relief: background glow becomes raised
material, and specular highlights become spikes. This instead builds height
from two parts and adds them:

  dome    a distance transform of the ALPHA silhouette, so the subject bulges
          in the middle and falls to nothing at its outline. This carries the
          shape and is what makes it read as an object rather than a stamp.
  detail  luminance *relative to the subject's mean*, so mid-tones leave the
          dome alone while bright marks rise and dark ones sink. Byte's
          circuit tracery rises, his eyes sink.

Pixels outside the silhouette get --floor, a flat base that OpenSCAD buries
inside the cap. Without it, surface() would emit zero-thickness geometry
wherever the image is empty.

Pure PIL -- no numpy/scipy.
"""
import argparse
import sys
from PIL import Image, ImageFilter


def distance_transform(mask, w, h):
    """Chamfer distance to the nearest False pixel. Two passes, 3-4 weights."""
    INF = 1 << 30
    d = [0 if not mask[i] else INF for i in range(w * h)]

    for y in range(h):
        for x in range(w):
            i = y * w + x
            if d[i] == 0:
                continue
            best = d[i]
            if x > 0:
                best = min(best, d[i - 1] + 3)
            if y > 0:
                best = min(best, d[i - w] + 3)
                if x > 0:
                    best = min(best, d[i - w - 1] + 4)
                if x < w - 1:
                    best = min(best, d[i - w + 1] + 4)
            d[i] = best

    for y in range(h - 1, -1, -1):
        for x in range(w - 1, -1, -1):
            i = y * w + x
            if d[i] == 0:
                continue
            best = d[i]
            if x < w - 1:
                best = min(best, d[i + 1] + 3)
            if y < h - 1:
                best = min(best, d[i + w] + 3)
                if x < w - 1:
                    best = min(best, d[i + w + 1] + 4)
                if x > 0:
                    best = min(best, d[i + w - 1] + 4)
            d[i] = best
    return d


def main():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("image")
    p.add_argument("-o", "--output", required=True)
    p.add_argument("--size", type=int, default=128,
                   help="output resolution. 128 is already finer than a 0.4mm "
                        "nozzle can print at keycap scale (default 128)")
    p.add_argument("--dome", type=float, default=1.0, help="weight of the silhouette dome")
    p.add_argument("--detail", type=float, default=0.35, help="weight of the luminance detail")
    p.add_argument("--curve", type=float, default=0.55,
                   help="dome profile exponent: 1 is a cone, lower is rounder")
    p.add_argument("--floor", type=float, default=0.18,
                   help="height of the buried base, as a fraction of full scale")
    p.add_argument("--alpha-threshold", type=int, default=128)
    p.add_argument("--margin", type=float, default=0.04,
                   help="blank border kept around the subject, as a fraction "
                        "of its size (default 0.04)")
    p.add_argument("--smooth", type=float, default=1.4,
                   help="Gaussian blur radius in output pixels. The distance "
                        "transform is integer-weighted, so without this the "
                        "dome comes out in visible terraces (default 1.4)")
    p.add_argument("--no-crop", action="store_true",
                   help="keep the source framing instead of cropping to the "
                        "subject. Use when several keys must share a scale.")
    args = p.parse_args()

    im = Image.open(args.image).convert("RGBA")
    if im.split()[-1].getextrema()[0] == 255:
        sys.exit("error: image has no transparency, so there is no silhouette to "
                 "work from. Cut the background out first.")

    # Crop to the subject before scaling, or most of the key is empty margin --
    # the source frames Byte at about a quarter of the image.
    if not args.no_crop:
        box = im.split()[-1].point(lambda v: 255 if v >= args.alpha_threshold else 0).getbbox()
        if box is None:
            sys.exit("error: nothing above the alpha threshold")
        w, h = box[2] - box[0], box[3] - box[1]
        pad = int(round(max(w, h) * args.margin))
        im = im.crop((box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad))

    n = args.size
    im.thumbnail((n, n), Image.LANCZOS)
    canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    canvas.paste(im, ((n - im.width) // 2, (n - im.height) // 2))
    im = canvas

    px = list(im.convert("RGBA").getdata())
    mask = [p[3] >= args.alpha_threshold for p in px]
    inside = sum(mask)
    if not inside:
        sys.exit("error: nothing above the alpha threshold")

    dist = distance_transform(mask, n, n)
    dmax = max(dist) or 1

    lum = [(0.299 * r + 0.587 * g + 0.114 * b) / 255.0 for r, g, b, _ in px]
    mean = sum(l for l, m in zip(lum, mask) if m) / inside

    raw = []
    for i in range(n * n):
        if not mask[i]:
            raw.append(None)
            continue
        dome = (dist[i] / dmax) ** args.curve
        raw.append(args.dome * dome + args.detail * (lum[i] - mean))

    vals = [v for v in raw if v is not None]
    lo, hi = min(vals), max(vals)
    span = (hi - lo) or 1.0
    head = 1.0 - args.floor

    # Background is the floor, NOT zero. A zero-valued pixel makes OpenSCAD's
    # surface() drop the whole solid's base to -1 to avoid zero thickness,
    # which throws off the scaling the .scad side relies on.
    base = int(round(args.floor * 255))
    out = Image.new("L", (n, n))
    out.putdata([base if v is None
                 else int(round((args.floor + head * (v - lo) / span) * 255))
                 for v in raw])
    if args.smooth > 0:
        out = out.filter(ImageFilter.GaussianBlur(args.smooth))
    out.save(args.output)

    print(f"wrote {args.output}  {n}x{n}")
    print(f"  silhouette covers {inside / (n * n):.1%} of the frame")
    print(f"  floor {args.floor:.2f} of full scale -- key_heightmap() buries it")
    print(f"  use: key_heightmap(\"{args.output}\", size = 12, relief = 1.5, "
          f"base = {args.floor})")


if __name__ == "__main__":
    main()
