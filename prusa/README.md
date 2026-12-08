# Cheat sheet

Headless slicing for the Ender-3. `slice.py` for anything, `build_key.py` for
keycaps.

## Slice anything

    slice                        pick a file, set the options, done
    slice cardbox.stl            skips the file picker
    slice cardbox.stl -p fine    opens with fine already chosen

Every question is on one screen:

    Slice  cardbox.stl

  ▸ Quality   draft 0.28  [normal 0.20] fine 0.12  ultra 0.10
    Vase      [no] yes
    Supports  [no] yes
    Adhesion  [none] raft  skirt  brim

    ↑↓ question   ←→ value   ⏎ slice   esc cancel

Anything given on the command line arrives pre-set and can still be changed.
With no terminal attached nothing is asked and the command line is used as it
stands, so this works in scripts and pipes too. The menu draws on the terminal
and the gcode path goes to stdout, so `$(slice thing.stl)` captures the path
and nothing else.

No dependencies beyond python3. It is a wrapper around `prusa/slice.py`, which
you can call directly:

    ./prusa/slice.py cardbox.stl                 # normal quality
    ./prusa/slice.py cardbox.scad                # renders it first
    ./prusa/slice.py part.stl -p draft
    ./prusa/slice.py part.stl --support-material --brim-width 5
    ./prusa/slice.py a.stl b.scad                # both, side by side on the plate
    ./prusa/slice.py pot.scad --vase             # single-wall spiral, no top

Writes `<name>-<time>.gcode` into the scad directory — wherever you ran it
from — and prints that path, and nothing else, to stdout.

| flag | does |
|---|---|
| `-p NAME` | quality: `draft` 0.28, `normal` 0.20, `fine` 0.12, `ultra` 0.10 |
| `--vase` | spiral vase: one continuous single-wall loop, no top, no infill |
| `-D 'x=1'` | set an OpenSCAD variable, for `.scad` input. Repeatable |
| `-o FILE` | write somewhere else |
| `--name X` | override the output stem |
| `--no-stamp` | leave the duration off the filename |
| `--keep-old` | don't delete the previous build of the same name |
| anything else | passed to PrusaSlicer — every config key works as a flag |

`--vase` prints the wall as one rising spiral: one perimeter, no top layers,
no infill, no supports. The floor stays. One model at a time — PrusaSlicer will
only spiralise a single object. The wall comes out exactly one extrusion wide
(0.44mm), so for something that has to hold its shape add
`--external-perimeter-extrusion-width 0.8`.

Adhesion defaults to **none**, and none means none: no skirt, no brim, no raft.
The profiles carry no skirt because `START_GCODE` already primes the nozzle with
two full-length lines up the left of the bed, so a skirt was only ever a loop to
cut off a part that asked for nothing.

| adhesion | flag | what it does |
|---|---|---|
| `none` | — | the part, and nothing else |
| `raft` | `--raft-layers 3` | three layers underneath, the part lifted 0.2mm off them |
| `skirt` | `--skirts 1` | one loop, 3mm out, two layers tall. Touches nothing |
| `brim` | `--brim-width 5` | 5mm collar fused to the first layer. Holds warpers down |

Passing any of those flags yourself pre-selects that option and keeps your
number, so `slice part.stl --brim-width 12` opens on brim at 12mm.

`prusa-slicer --help-fff` lists every config key. Profiles live in
`prusa/ender3-*.ini`; edit `build_profile.py` and re-run it to change them.

## Print it

    octoprint cardbox.stl        slices it, then prints it
    octoprint cardbox.gcode      prints it
    pq cardbox.stl               slices it and puts it on the queue
    pq                           show the queue

`octoprint` starts the print now; `pq` adds to the HASS print queue, which only
ever advances when someone says the bed is clear. Both take a model or a gcode
file, and a model opens the same menu.

## Print a key

    ./prusa/build_key.py byte                    # one key
    ./prusa/build_key.py byte terminal calendar  # several, on one plate

Writes `keycap-<names>-<time>.gcode` and prints that path (and nothing else) to
stdout, so it can be piped:

    octoprint upload "$(./prusa/build_key.py byte)"

| flag | does |
|---|---|
| `-o FILE` | write somewhere else |
| `--pause m0` | stop for a filament change (default `none`). Also `m600`, `m25` |
| `--no-stamp` | leave the `-34M` duration off the filename |
| `--keep-old` | don't delete the previous build of the same key |
| `--keep` | keep the intermediate STLs and half-gcodes |
| anything else | passed to PrusaSlicer, e.g. `--brim-width 4 --support-material` |

## Add a key

Two edits in `reddragon_keys.scad`:

    keys = [
      ["mykey",  1,  "uni",  "2d"],            // name, width in u, profile, art
    ];

    module key_art(name) {
      ...
      else if (name == "mykey") key_text("OK", size = 5);
    }

Art column:

| value | means | extra columns |
|---|---|---|
| `"2d"` | text / SVG / polygon, raised off the top face | — |
| `"3d"` | solid geometry sitting on the top face | height, and optionally colour-change height |
| `"-"` | plain cap, no art | — |

For `"3d"` put the artwork's height in column 5 — OpenSCAD can't measure it:

    ["byte",  1, "uni", "3d", 1.2, 0.7],   // 1.2mm tall, colour change 0.7mm in

## Look at it before printing

Set `key` and `part` at the top of `reddragon_keys.scad`, then F5 / F6.

| `part` | shows |
|---|---|
| `print` | the finished key |
| `preview` | two-tone, so you can see where the artwork sits |
| `plate` | everything in `plate_keys`, spaced for printing |
| `sheet` | every key in the table, on real 19.05mm centres |
| `test` | one stem mount, to check the fit |
| `gauge` | five stem mounts at stepping tolerances, labelled |
| `lower` / `upper` | the two halves `build_key.py` slices separately |
| `body` / `inlay` | flush-inlay pair, for a multi-material printer |

Rendering prints a plan to the console — heights, where the split lands, and
the Cura layer numbers if you slice by hand.

## Fit

Print `part = "gauge"`, push each onto a switch, and put the number that fits
into `stem_tol` in `keycap.scad`.

| setting | default | for |
|---|---|---|
| `stem_tol` | `tolerance("loose")` 0.5 | how tight the cap grips the switch |
| `stem_style` | `"outemu"` | `"mx"` for a switch with a bare cross stem |
| `shroud_w/d/h` | collar size | clearance for the raised ring around the stem |
| `stem_tabs` | `true` | one sacrificial layer holding the stem to the plate |

The tabs must be trimmed out before a switch will seat. They sit exactly where
the collar lands; without them the stem lifts off the bed.

## Shape

Heights are the front and back edges of the top face — measure a real cap:

    key_rows = [
      //     front  back  y-shift
      ["uni",  9.6, 10.9,  0.0],
    ];

| setting | default | for |
|---|---|---|
| `key_units` | 1 | width: 1.25, 1.5, 2.25 … |
| `key_dish` | `"flat"` | `"cyl"` / `"sph"` for a scooped top. Artwork needs flat |
| `key_wall` / `key_roof` | 1.4 / 1.2 | shell thickness |
| `key_top_inset` | 2.6 | how far the top face pulls in from the base |

## Speed vs finish

The cap is sliced in two: coarse below the split, fine above.

| setting | default | for |
|---|---|---|
| `layer_h_fast` | 0.28 | the bulk of the cap |
| `layer_h_fine` | 0.10 | the top face and artwork |
| `split_coarse_layers` | 0 | coarse layers allowed on the raked top face |

A raked face terraces by `layer_height / tan(rake)`. At 5.7° that is **10x the
layer height**, so a coarse layer leaves a 2.8mm step and a fine one 1.0mm.
Keep `split_coarse_layers` at 0. Drop `layer_h_fine` to 0.05 to halve the
terraces, at roughly +10 minutes on a plate of three.

Changing either layer height means regenerating the profiles:

    python3 prusa/build_profile.py

## Two colours

    ./prusa/build_key.py byte --pause m0

`m0` works on stock Marlin. `m600` is cleaner but needs firmware built with
`ADVANCED_PAUSE_FEATURE` — this printer ignores it silently. `m25` is for
OctoPrint.

The change goes where the plan says. On a stamp that is the engraving floor, so
the raised surface takes the new colour and the sunk detail keeps the old.
Mixing keys that want it at different heights on one plate is refused with a
warning — only one change fits in a file.

## Artwork from an image

    ./art/stamp.py icon.png --name foo --largest-only    # outline + engraving
    ./art/heightmap.py icon.png -o art/foo.png          # smooth relief
    ./art/icons.py                                       # the drawn terminal/calendar

Each prints the `key_stamp()` / `key_heightmap()` call to paste into
`key_art()`. Needs a transparent PNG. See `art/README.md` for the options.

## Post-processing gcode from elsewhere

    ./keycap_gcode.py out.gcode --slow-at 39 --speed 40 --change-at 45

Inserts speed changes and pauses into gcode from any slicer. Layer numbers are
the zero-based `;LAYER:` index.
