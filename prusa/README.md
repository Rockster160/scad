# Keycap toolchain

Model → G-code without opening a slicer GUI.

    ./prusa/build_key.py esc
      lower: 31 layers to Z8.6
      upper: 10 layers, raised to Z8.6-9.6
      time:  8m 25s fast + 2m 39s fine = 11m 4s
      pause: m600 before the first layer above Z9.2
      split at 8.6mm, colour change above Z9.2, pause=m600
      -> esc-11M.gcode

`esc` is a key name from the `keys` table in `reddragon_keys.scad`. Add a row
there plus a branch in `key_art()` and the name works here immediately --
nothing in the toolchain is per-key. Artwork can be text, an imported SVG, or
a 3D topper; see that file's header.

## Files

| file | what it does |
|---|---|
| `build_key.py` | the one command. Render → slice → splice → stamp. |
| `build_profile.py` | regenerates the three `.ini` profiles. Run after changing a printer setting. |
| `resolve_bundle.py` | flattens PrusaSlicer's vendor `inherits` chain into plain values. Used by `build_profile.py`. |
| `splice.py` | joins two sliced halves into one print. |
| `gcode_util.py` | shared: duration parsing/formatting, pause blocks. |
| `../keycap_gcode.py` | standalone post-processor for G-code sliced elsewhere. |
| `keycap-fast.ini` | 0.28mm, the bulk of the cap. |
| `keycap-upper.ini` | 0.10mm, the top and legend. No skirt/brim/bottom layers — it lands on the lower half, not a bed. |
| `keycap-fine.ini` | 0.10mm throughout, for printing a whole cap fine. |

## Where the numbers come from

Nothing is duplicated between the model and the toolchain. `keycap.scad`'s
`key_print_plan()` echoes everything when you render a part, and
`build_key.py` parses that echo:

    --- print plan: key-up, 0.2mm layers, 48 layers total ---
      0.00 - 7.8mm   shell and cavity, mostly air  -- FAST
      7.8 - 9mm      roof bridge and top face      -- SLOW + ironing
      9 - 9.6mm      raised legend                 -- SLOW
      split at 8.6mm = 31 coarse layers
      Cura ChangeAtZ      > Change Layer = 39
      colour change at Z9.2 = 2 legend layers in body colour first
      Cura FilamentChange > Layer        = 47   (single-resolution print)

Change a layer height, the cap height, or `legend_swap_layers`, and every
number above re-derives.

## Pausing for the filament change

`--pause m0` (default) writes the park/retract/resume moves itself and waits on
`M0` for the LCD knob. It needs no firmware support beyond a display.

`--pause m600` is Marlin's own filament-change command and gives the cleanest
swap **when supported** — it parks, unloads and prompts by itself. It needs
firmware built with `ADVANCED_PAUSE_FEATURE`. Stock Creality firmware does not
have it and **ignores the command silently**: the print runs straight through
in one colour with nothing in the log to say why. That is what happened on the
first two-colour attempt here.

`--pause m25` is for hosts that intercept pause over USB, such as OctoPrint.

`m0` is confirmed working on this printer.

`legend_swap_layers` in `keycap.scad` sets how far into the artwork the swap
happens — 2 layers by default. Swapping exactly at the artwork's base leaves
the nozzle resuming, oozing and unpurged, onto the layer that bonds it to the
top face, then dragging across a finished surface. Cost: the bottom of the
artwork stays body-coloured.

A stamp wants the swap at the **engraving floor** instead (`height - depth`),
so the raised surface prints in the new colour while the sunk features keep the
body colour. That is column 6 in the keys table.

## Filenames

The estimate is stamped in as `-1H26M` / `-13H2M` / `-11M`, matching the
existing convention, so the ETA is readable from the filename. `--no-stamp`
turns it off.

Because the tag is part of the name, a re-run at a different speed would
otherwise land beside its predecessor rather than replacing it. Each build
removes earlier stamped builds *of the same key* and says so:

    superseded esc-11M.gcode
    -> esc-12M.gcode

Other keys are never touched. `--keep-old` disables it. The estimate is the sum of both halves — the surviving footer
would otherwise describe only the fine section.

Note: `keycap_gcode.py --slow-at` changes real print time via `M220` but the
slicer's estimate does not know that, so a file stamped before such a change
will read short.

## Why not Cura

`CuraEngine` runs standalone but dies on settings the Python GUI resolves
before handing them over (`roofing_layer_count` and friends) and writes a
0-byte file. Cura's profiles are formulas and inheritance, not values, and the
GUI is the resolver. PrusaSlicer's exported configs are self-contained.

The Cura settings were carried over: start G-code from
`definition_changes`, end G-code from `creality_base.def.json`, 220×220 bed,
the HighSpeed profile's speeds, and 200/50 with a 5mm retract measured out of
previously sliced files. Cura's `{material_*}` placeholders became
PrusaSlicer's `[first_layer_*]`.

## Why the split is necessary

PrusaSlicer's CLI ignores per-object layer height. Both mechanisms were tested
by injecting them into a 3MF and neither has any effect headlessly:

  - `<layer_config_ranges>` in `Metadata/Slic3r_PE_model.config`
  - `layer_height_profile` object metadata

A whole-object 0.1mm range still sliced at 0.28mm. Both are plater-only.

### How the split height is chosen

`keycap.scad` solves for it, because it must satisfy two grids at once:

  - the coarse half's grid, `first_layer + n*layer_height` — off this the two
    halves do not meet, and `splice.py` refuses to join them;
  - the fine half's grid, so the legend base lands exactly on a layer boundary
    and the colour change is not a fraction of a layer early.

Of the heights satisfying both between the roof and the top face it takes the
highest — the least time spent printing slowly. For the default 9.6mm cap that
is 8.6mm. If nothing satisfies both, `key_print_plan()` asserts rather than
producing halves that silently do not meet.

`splice.py` only works because these profiles set `use_relative_e_distances`;
with absolute E the two files' extruder positions would not agree. It refuses
to splice if the lower half's actual top Z does not match the requested shift,
if either file lacks `M83`, or if either lacks the expected two `;TYPE:Custom`
blocks.

## Measured

Single 1u cap, one layer height throughout:

    0.28mm   35 layers    9m 08s
    0.20mm   48 layers   15m 48s
    0.12mm   79 layers   21m 11s
    0.10mm   95 layers   25m 13s

Split 0.28/0.10 at 8.6mm: 41 layers, **11m 04s** — the top 1mm and the whole
legend still at 0.10mm.

## Slicing without the split

    prusa-slicer --export-gcode --load prusa/keycap-fast.ini -o esc.gcode esc.stl
    ./keycap_gcode.py esc.gcode --slow-at 39 --change-at 47

Any config key works as a flag and overrides the profile. `keycap_gcode.py`
handles both Cura's `;LAYER:n` and PrusaSlicer's `;LAYER_CHANGE` markers.
