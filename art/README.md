# Artwork

Two ways to get an image onto a key. Both need a transparent PNG -- the alpha
channel is the silhouette, and both scripts refuse an opaque image rather than
guessing at a background.

| | `stamp.py` | `heightmap.py` |
|---|---|---|
| result | outline raised as a slab, features engraved into it | the whole image as smooth relief |
| use for | graphic artwork, line work, faces | sculptural artwork where form matters |
| at keycap scale | every feature is a full-depth step -- reads clearly | gradients a 0.4mm nozzle has to approximate |
| mesh | ~1.5k facets, ~5s | ~28k facets, ~14s |
| module | `key_stamp()` | `key_heightmap()` |

Byte uses `stamp.py`.

---

# stamp.py

    ./art/stamp.py icon.png --name byte --bright 0.86 --blob 3         --halo 4 --inset 4 --drop-at 165,60 --despeckle 50

Writes `<name>_body.svg`, `<name>_detail.svg` and a preview PNG, and prints
the `key_stamp()` call. Both SVGs share one coordinate frame, which is why
`key_stamp()` takes `px` rather than resizing each to fit -- resizing them
independently would knock them out of registration.

## Which features get engraved

  - **dark** -- luminance below `--dark`. Byte's eyes and mouth.
  - **thin** -- luminance above `--bright`, minus anything surviving a
    morphological opening. Highlights on a glossy subject are blobs and get
    dropped; line work is thin and survives. `--halo` grows the rejected blobs
    before subtracting, because their edges are ragged and would otherwise
    survive as speckle.

Both are restricted to the silhouette eroded by `--inset`, which drops the rim
light that otherwise traces the whole outline.

`--despeckle` runs **before** `--fill`. Order matters: a glossy sparkle is many
small components, and filling first merges them into one solid blob that then
looks deliberate.

## When automatic selection fails

Expect it to. On Byte, the glossy patch beside his circuit could not be
separated from real features by any measure tried:

  - *thinness* -- both are thin
  - *size* -- the patch is larger than his mouth
  - *density in bounding box* -- rejecting dense shapes also killed the
    circuit's central stem
  - *colour* -- the patch is measurably **whiter** than the circuit
    (RGB 250,251,253 vs 244,253,255)

It also lands in the dark mask, not the bright one, so `--thin-box` misses it,
and its bounding box overlaps his right eye so no `--exclude` rectangle
separates them either.

Use `--list` to print every engraved shape's bounding box, then `--drop-at X,Y`
to delete the one containing that pixel. Surgical, visible in the preview, and
independent of shape. That is what Byte's `--drop-at 165,60` does.

## Colour change

A stamp wants the filament swap at the **engraving floor** (`height - depth`),
not just above the base. Then the raised surface prints in the new colour while
the sunk features keep the body colour, so they read as colour rather than only
as shadow. That is column 6 in the keys table -- 0.7 for Byte's 1.2mm slab with
a 0.5mm engraving.

---

# heightmap.py

`heightmap.py` turns a transparent PNG into a height map for OpenSCAD's
`surface()`, used by `key_heightmap()` in keycap.scad.

    ./art/heightmap.py icon.png -o art/icon_height.png

It prints the `key_heightmap()` call to paste into `key_art()`.

## Why not just use luminance

Straight luminance→height fails on artwork like this: a glow around the
subject becomes raised material, and specular highlights become spikes. The
script instead adds two components:

  - **dome** — a distance transform of the alpha silhouette, so the subject
    bulges in the middle and falls to nothing at its outline. This is what
    makes it read as an object rather than a stamp.
  - **detail** — luminance *relative to the subject's mean*, so mid-tones
    leave the dome alone while bright marks rise and dark ones sink. Byte's
    circuit tracery rises; his eyes and mouth sink.

The source therefore needs an alpha channel; the script refuses an opaque
image rather than guessing at a background.

## Options worth knowing

| flag | why |
|---|---|
| `--smooth` | the distance transform is integer-weighted, so without a blur the dome comes out in visible terraces. Default 1.4. |
| `--detail` | lower it if the artwork's highlights read as noise. |
| `--size` | 128 is already finer than a 0.4mm nozzle resolves at keycap scale. Lower it if OpenSCAD gets slow — the mesh is ~28k facets at 128. |
| `--no-crop` | by default the subject is cropped to fill the frame. Turn that off when several keys must share a scale. |

## Buried base

The map's background is a flat floor, not zero — a zero-valued pixel makes
`surface()` drop the solid's base to −1 and throw off the scaling.
`key_heightmap()` sinks that floor inside the cap's roof so only the relief
stands proud, and asserts if the floor is thicker than `key_roof`.

## Files

  - `logo.svg` — sample 2D artwork so `key_svg()` runs out of the box.
  - `byte_height.png` — generated from Byte's icon in ~/code/Portfolio
    (`public/byte_favicon/web-app-manifest-512x512.png`).
