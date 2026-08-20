// Custom keycaps for the RedDragon board.
//
// QUICK START
//   1. Add a row to `keys` and a branch to key_art() -- that is the whole
//      per-key definition. Nothing else in this file is key-specific.
//   2. Set `key` to the one you want, F5 to preview / F6 to render.
//      The console prints the plan: heights, split, filament-change layer.
//   3. Print it:  ./prusa/build_key.py esc     -> esc-11M.gcode
//
// ARTWORK can be any of three things, chosen by the "art" column:
//   "2d"  text, an imported SVG, a polygon -- becomes a RAISED legend in a
//         second filament colour. This is the usual one.
//   "3d"  any solid geometry -- unioned onto the top face as a topper. Put
//         its height in column 5 so the print plan and the colour change land
//         in the right place; OpenSCAD cannot measure geometry.
//   "-"   no artwork, plain cap.
//
// ARTWORK FROM AN IMAGE is a special case of "3d". Two ways, both needing a
// transparent PNG so there is a silhouette to work from:
//
//   ./art/stamp.py icon.png --name foo        -> key_stamp()
//     The outline raised as a slab with its features engraved into it. Use
//     this for graphic artwork -- every feature is a full-depth step, which
//     reads far better at keycap scale than a gradient. The "byte" key below
//     is a worked example.
//
//   ./art/heightmap.py icon.png -o art/foo.png -> key_heightmap()
//     The whole image as smooth relief. Use for sculptural artwork where the
//     form matters more than the linework. Heavier: ~28k facets vs ~1.5k.
//
// Both print the exact call to paste into key_art(). See art/README.md.
//
// TWO THINGS THAT WILL BITE YOU
//   - Print part = "test" FIRST and tune stem_tol in keycap.scad until a cap
//     pushes onto a switch snugly. That number is printer-specific.
//   - Artwork must fit the usable top face -- 13mm square at 1u, wider for
//     bigger keys -- or it gets clipped. "ESC" at size 4.5 is 12.07mm and
//     fits; at 5.5 it did not.
//
// Geometry lives in keycap.scad, the toolchain in prusa/README.md. The
// printing notes near the bottom cover the alternative workflows.

include <keycap.scad>

/* ================================================================== KEYS ==
   name        units  profile  art    art height   swap height (both "3d" only)
   ------------------------------------------------------------------------ */
keys = [
  ["esc",        1,    "uni",  "2d"],
  ["enter",      2.25, "uni",  "2d"],
  ["shift",      2.25, "uni",  "2d"],
  ["logo",       1,    "uni",  "2d"],       // an SVG rather than text
  ["dragon",     1,    "uni",  "3d",  6],   // a solid model, 6mm tall
  ["byte",       1,    "uni",  "3d",  1.2,  0.7], // stamp: swap at its floor
  ["terminal",   1,    "uni",  "2d"],            // raised marks only, no slab
  ["calendar",   1,    "uni",  "3d",  1.2,  0.7], // drawn stamp, art/icons.py
  ["blank",      1,    "uni",  "-" ],
];

// "2d" artwork is legend_h tall, set by legend_layers in the overrides below.
// "3d" artwork needs its height in column 5: OpenSCAD cannot measure geometry,
// and the print plan needs it to place the colour change and report the total.
// It is only used for planning, not for the shape itself.
//
// Column 6 is optional and moves the colour change. Without it the swap sits
// legend_swap_layers into the artwork. A STAMP wants it at the engraving floor
// (height - depth) instead: then the raised surface prints in the new colour
// while the sunk features keep the body colour, so they read as colour and not
// just as shadow. Byte's 1.2mm slab with a 0.5mm engraving gives 0.7.

// The artwork itself. One branch per key; 2D or 3D to match its "art" column.
module key_art(name) {
  if (name == "esc")        key_text("ESC", size = 4.5);
  else if (name == "enter") key_text("ENTER", size = 5);
  else if (name == "shift") key_text("SHIFT", size = 5);
  else if (name == "logo")  key_svg("art/logo.svg", size = 9);
  else if (name == "dragon") dragon_blob();
  else if (name == "byte")
    // Byte's outline raised as a slab, with his face and circuit tracery sunk
    // into it. Regenerate with:
    //   ./art/stamp.py <icon>.png --name byte --bright 0.86 --blob 3 \
    //       --halo 4 --inset 4 --drop-at 165,60 --despeckle 50 \
    //       --largest-only --exclude 0,150,240,186
    // --largest-only drops the floating droplets. The --exclude band keeps the
    // melt puddle but removes its streaky engraving, so it reads as one smooth
    // shape. (--clip-bottom would cut the puddle off entirely, but the flat
    // edge it leaves looks wrong.)
    // grow=0.15 widens every engraved stroke by 0.3mm total. Without it three
    // of the four circuit traces are 0.10mm wide, and a groove narrower than
    // one extrusion (0.42mm on a 0.4 nozzle) does not cut at any speed.
    // --drop-at removes the glossy patch beside the circuit; see art/README.md
    // for why no automatic measure separates it. `height` must match the 3D
    // artwork height in the keys table above.
    key_stamp("art/byte_body.svg", "art/byte_detail.svg",
              px = [240, 186], size = 12, height = 1.2, depth = 0.5,
              grow = 0.15);
  // Drawn rather than traced, by ./art/icons.py -- every engraved stroke is
  // sized above the extrusion width there, so nothing needs a grow here.
  // "2d": the caret and cursor are raised straight off the cap's top face,
  // with no slab behind them. 8mm keeps the same proportions the stamp had.
  else if (name == "terminal") key_svg("art/terminal_detail.svg", size = 8);
  else if (name == "calendar")
    key_stamp("art/calendar_body.svg", "art/calendar_detail.svg",
              px = [240, 200], size = 11, height = 1.2, depth = 0.5);
  else assert(false, str("key_art(): no artwork defined for \"", name, "\""));
}

// Placeholder topper -- replace with import("art/dragon.stl") or your own.
module dragon_blob() {
  hull() {
    cylinder(d = 9, h = 0.6);
    translate([0, 0, 3.5]) sphere(d = 5);
  }
}

/* ============================================================== SELECTION ==
   key  -- which row of `keys` above
   part -- what to emit for it:
             print    the printable key, as-is, key-up          (default)
             lower    bottom half, for the two-resolution split
             upper    top half, ditto -- both driven by build_key.py
             preview  two-tone render so you can see the artwork placement
             body     recessed-legend cap, printed top-face-down
             inlay    matching flush inlay, needs a multi-material printer
             test     stem fit test at the current stem_tol
             gauge    a strip of mounts at stepping tolerances, labelled --
                      print this first and read the fit off it
             sheet    every key in `keys`, laid out on real 19.05mm centres
             plate    the keys named in `plate_keys`, spaced for printing
                      several at once. prusa/build_key.py does this for you
                      when given more than one name.
   ------------------------------------------------------------------------ */

key  = "esc";
part = "print";

// Which keys go on a shared plate, and how far apart. Spacing is generous on
// purpose: these are separate objects, not a keyboard layout.
plate_keys  = ["byte", "terminal", "calendar"];
plate_pitch = 24;

/* -------------------------------------------------------------- overrides
   Anything from keycap.scad's config block can be reassigned here.

   GOTCHA: an override is evaluated where the *include* sits, not where you
   wrote it -- so it can only use literals or things keycap.scad already
   defines. `legend_h = layer_h * 3;` with a local layer_h silently yields
   undef. Keep overrides literal.
   ------------------------------------------------------------------------ */

// The stem mount comes from keycap.scad's "outemu" style, which follows
// outemu_connector() in outemu_btn.scad -- the action button's mount. Collar
// clearance defaults to the measured envelope there, so nothing is overridden
// here. Raise stem_tol a level if a cap still will not seat.

// Ribs off. They exist to tie the stem post to the cap walls, but the Outemu
// collar needs 5.6mm of the 7.8mm cavity cleared, so only 2.2mm of rib
// survives near the stem -- almost no bracing, in the one zone where there is
// just 0.25mm of clearance to the collar. The post still ties into the roof,
// which is how most keycaps are built anyway.
key_ribs      = false;

key_dish      = "flat";  // raised and inlaid artwork both REQUIRE flat (asserted)
layer_h       = 0.2;     // match your slicer. Cura's Ender-3 default is 0.28.
legend_layers = 3;       // legend_h is derived from these two

/* ================================================================ RENDER ==
   Generic from here down -- you should not need to edit anything below.
   ------------------------------------------------------------------------ */

function key_def(n) =
  let(i = search([n], keys)[0])
  is_num(i) ? keys[i]
            : assert(false, str("no key named \"", n, "\" in `keys`"));

this      = key_def(key);
this_u    = this[1];
this_p    = this[2];
this_art  = this[3];
this_h    = len(this) > 4 ? this[4] : undef;   // 3D artwork height
this_swap = len(this) > 5 ? this[5] : undef;   // optional swap height

// Any key by name, so a plate can mix them.
module key_named(n) {
  row = key_def(n);
  u = row[1]; p = row[2]; a = row[3];
  h  = len(row) > 4 ? row[4] : undef;
  sw = len(row) > 5 ? row[5] : undef;

  if (a == "3d") {
    assert(!is_undef(h),
           str("key \"", n, "\" is 3D artwork but has no height in column 5"));
    key_print_plan(u, p, h, sw);        // keycap_raised() does its own
    keycap(u, p) key_art(n);
  }
  else if (a == "2d") keycap_raised(u, p) key_art(n);
  else                keycap(u, p);
}

module this_key() { key_named(key); }

// Colour-change height for a key, so a plate can check they agree.
function key_swap_h(n) =
  let(row = key_def(n))
  row[3] == "3d" && len(row) > 5 ? row[5]
                                 : legend_swap_layers * layer_h_fine;

module plate() {
  // One gcode gets ONE colour change. If the keys on a plate want it at
  // different heights, whichever is echoed first wins and the rest come out
  // wrong -- silently, since nothing else would complain.
  swaps = [for (n = plate_keys) key_swap_h(n)];
  if (len(plate_keys) > 1)
    for (i = [1 : len(plate_keys) - 1])
      if (abs(swaps[i] - swaps[0]) > 1e-6)
        echo(str("WARNING: \"", plate_keys[i], "\" wants the colour change ",
                 swaps[i], "mm into its artwork but \"", plate_keys[0],
                 "\" wants ", swaps[0], "mm -- only one can be honoured. ",
                 "Print them separately, or use --pause none."));

  for (i = [0 : len(plate_keys) - 1])
    translate([i * plate_pitch, 0, 0])
    key_named(plate_keys[i]);
}

if (part == "print")   this_key();
if (part == "lower")   key_below() this_key();
if (part == "upper")   key_above() this_key();

if (part == "plate")       plate();
if (part == "plate_lower") key_below() plate();
if (part == "plate_upper") key_above() plate();
if (part == "test")    stem_test();
if (part == "gauge")   stem_gauge();

if (part == "preview")
  if (this_art == "2d") key_preview(this_u, this_p) key_art(key);
  else                  this_key();

// The flush-inlay pair is a 2D-artwork feature: it splits the cap along a
// legend outline, which a solid topper does not have.
module require_2d(what) {
  assert(this_art == "2d",
         str("part=\"", what, "\" needs 2D artwork, but key \"", key,
             "\" is art \"", this_art, "\""));
}

if (part == "body") {
  require_2d("body");
  key_print(this_u, this_p) keycap_body(this_u, this_p) key_art(key);
}

if (part == "inlay") {
  require_2d("inlay");
  key_print(this_u, this_p) keycap_inlay(this_u, this_p) key_art(key);
}

// Every key side by side, on real switch centres, to sanity-check spacing
// and artwork sizing before committing to a print run.
if (part == "sheet")
  for (i = [0 : len(keys) - 1])
    let(k = keys[i][0], u = keys[i][1], p = keys[i][2], a = keys[i][3])
    translate([key_pitch * (i + 0.5) + kw(u) / 2, 0, 0])
    if (a == "3d")      keycap(u, p) key_art(k);
    else if (a == "2d") keycap_raised(u, p) key_art(k);
    else                keycap(u, p);

/* ---------------------------------------------------------------- printing
   DEFAULT: raised artwork, printed KEY-UP -- stem down, base on the plate.
   Everything above the top face is artwork and nothing else, so a single
   filament change part way up gives it in a second colour. It prints onto
   the finished top face, fully supported; the only bridging is the roof over
   the cavity, which the ribs cut into four short spans. Turn ironing on for
   the top face -- it is top solid infill now, not a surface pulled off the
   build plate.

   ONE COMMAND:

       ./prusa/build_key.py esc

   Renders both halves, slices each at its own layer height, splices them and
   writes esc-11M.gcode. The duration tag reads as an ETA and supersedes the
   previous build of that key. Extra slicer flags pass straight through:

       ./prusa/build_key.py esc --brim-width 4 --support-material

   Every number comes from key_print_plan(), echoed whenever you render.
   Nothing is duplicated between the model and the toolchain.

   THE FILAMENT CHANGE defaults to --pause m600. If your firmware lacks
   ADVANCED_PAUSE_FEATURE, use --pause m0, which writes its own
   park/retract/resume moves instead.

   legend_swap_layers (keycap.scad) sets how far into the artwork the swap
   happens -- 2 layers by default. Swapping exactly at its base leaves the
   nozzle resuming, oozing and unpurged, onto the layer that bonds artwork to
   top face, then dragging across a finished surface. The cost is that the
   bottom of the artwork stays body-coloured.

   BY HAND IN A SLICER: key_print_plan() also echoes Cura-ready layer numbers.
   They are Cura's zero-based ";LAYER:" index -- both ChangeAtZ and
   FilamentChange take the gcode marker, so do not add one yourself.

   PREVIEW (F5) vs RENDER (F6): F5 uses OpenCSG, which cannot draw an
   intersection that shares space with a difference -- it shows the
   intersection's first operand unclipped. Everything here is built from
   differences and plain extrusions to stay clear of that, but if you add your
   own intersection and the preview looks wrong, check F6 before believing it.
   ------------------------------------------------------------------------ */
