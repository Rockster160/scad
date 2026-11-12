// Parametric MX-compatible keycap foundation.
//
// Sized for RedDragon boards (Outemu / MX-clone switches: 19.05mm pitch,
// 4.0 x 1.3mm cross stem) but valid for any MX-compatible switch.
//
//   include <keycap.scad>
//   key_units = 1.5;   // any config var below can be reassigned after the
//   keycap();          // include -- last assignment in a scope wins
//
// Overrides must be literals: OpenSCAD evaluates them where the include sits,
// so an override referring to a variable you define locally will read undef.
//
// Three ways to decorate a key. All take their decoration as children:
//
//   1. keycap_raised() { key_text("ESC"); }   2D legend standing proud of the
//      top face. THE DEFAULT -- one nozzle, one filament change. Printed
//      key-up.
//   2. keycap_body() + keycap_inlay()         the same legend flush with the
//      top face, as two solids. Needs a multi-material printer; one nozzle
//      cannot change colour within a layer.
//   3. keycap() { my_dragon(); }              arbitrary 3D geometry unioned
//      onto the top face.
//
// Printing is driven from the model rather than typed into a slicer:
// key_print_plan() echoes every height and layer number the pipeline needs,
// and prusa/build_key.py reads them straight out of that echo. Render any
// part and read the console. See prusa/README.md for the toolchain and
// reddragon_keys.scad for worked examples.

include <support/vars.scad>

$fn = $preview ? 32 : 64;

/* ------------------------------------------------------------------ config */

key_pitch      = 19.05;  // switch spacing, 1u
key_gap        = 0.85;   // gap to neighbouring caps (base = pitch*u - gap)
key_units      = 1;      // width in u: 1, 1.25, 1.5, 1.75, 2, 2.25, 2.75, 6.25
key_profile    = "uni";  // row name from key_rows below

key_wall       = 1.4;    // side wall thickness
key_roof       = 1.2;    // material left under the dish
key_top_inset  = 2.6;    // how far each side pulls in from base to top
key_r_base     = 1.2;    // corner radius at the base
key_r_top      = 2.6;    // corner radius at the top

key_dish       = "cyl";  // "cyl" | "sph" | "flat"
key_dish_depth = 0.9;    // scoop depth at the centre of the top face

key_ribs       = true;   // internal ribs tying the stem to the walls
key_rib_w      = 1.0;

// MOUNT. "outemu" follows outemu_connector() in outemu_btn.scad -- the mount
// from the action button, which is known to fit these switches.
//
// An Outemu stem is not a bare MX cross. It is a hollow rectangular collar
// with the cross inside it, so the cap's post has to nest INSIDE the collar
// and around the cross. A plain cylindrical MX post fouls on the collar's rim
// -- that rim is the "border" around the stem -- and a socket cut only part
// way down bottoms out on the cross before the cap is seated. Hence: a
// rectangular post, and the cross cut clean through it.
stem_style     = "outemu";  // "outemu" | "mx"

stem_d         = 5.6;    // "mx" only: diameter of the round post
stem_depth     = 4.0;    // "mx" only: how deep the cross socket goes
stem_cross_w   = 4.0;    // MX cross arm length
stem_cross_d   = 1.3;    // MX cross arm thickness
stem_tol       = tolerance("loose");  // 0.5 -- press fit on the cross THICKNESS.
                                      // Print part="gauge" and read the fit off it.
// Clearance on the cross arm LENGTH, which is not a fit surface. Kept small on
// purpose: the collar leaves only ~0.8mm of post either side of the arm, so
// spending the full stem_tol here halves what is left to stand on.
stem_tol_len   = 0.15;

// Collar dimensions, from outemu_btn.scad. The post is sized off the inner
// cavity exactly as outemu_connector() does it; the outer figures are the
// measured envelope the ribs must keep clear of.
ou_out_w       = 6.95;   // collar inner reference, X
ou_out_d       = 5.3;    // collar inner reference, Y
ou_wall        = 0.4;    // collar wall
ou_collar_w    = 8.55;   // measured outer envelope, X
ou_collar_d    = 6.90;   // measured outer envelope, Y
ou_stem_h      = 5.6;    // how far the stem stands above the housing

// Clearance the ribs must leave for whatever surrounds the stem. Defaults to
// the Outemu collar; set to 0 to disable.
shroud_w       = ou_collar_w;
shroud_d       = ou_collar_d;
shroud_h       = ou_stem_h;
shroud_tol     = tolerance("loose");    // 0.5 -- this is clearance, not a fit

// SACRIFICIAL TABS. Printed key-up, the stem is two slender brackets alone in
// the middle of an open cavity -- ~11mm2 of plate contact with a 0.74mm waist.
// They lift, and the inside of the cap prints as a bird's nest. Nothing can
// brace them at full height, because the switch's collar occupies that space,
// so instead they get one layer of material tying them to the cap's outer
// wall. Snap or trim it out before fitting a switch; it has to go, since it
// sits exactly where the collar lands.
//
// A slicer brim was tried first and did not reach the centre. This is in the
// geometry so it cannot silently not happen.
stem_tabs      = true;
stem_tab_h     = 0.2;    // one layer at layer_h -- keep them easy to break

// A tab bar MUST be wider than the socket arm it crosses. The socket is cut
// out of the tabs, so a bar narrower than the arm gets consumed along the
// arm's whole length and stops short of the post -- at 1.2mm the Y tabs
// missed it by 0.075mm and anchored nothing. Derived, so it cannot drift out
// of step with the tolerances again.
stem_tab_w     = stem_cross_d + stem_tol + 0.6;

// A tab is only emitted if it meets the post over at least this much width.
// Below one extrusion width the slicer cannot render the join, so the tab
// prints as a loose bar that anchors nothing and just has to be cut off.
stem_tab_min   = 0.45;

// Legend depth is derived so it is always a whole number of layers -- a swap
// can only happen on a layer boundary. Override layer_h to match your slicer.
layer_h        = 0.2;    // slicer layer height
legend_layers  = 3;      // layers the legend occupies
legend_h       = layer_h * legend_layers;
legend_gap     = 0.0;    // 0 = shared face (multi-material), 0.1+ = glue-in part

// Is z a whole number of layers? The swap only lands cleanly if it is.
function on_layer_grid(z) = abs(z/layer_h - round(z/layer_h)) < 1e-6;

// Cura's FilamentChange and ChangeAtZ both take the gcode ";LAYER:" index,
// which is ZERO-based -- printed layer k is ";LAYER:(k-1)". FilamentChange
// adds the 1 back internally to skip the start-gcode block. So "start doing
// something different at height z" is simply the number of whole layers below
// z, and these values can be typed straight into Cura.
function cura_layer_at(z) = round(z / layer_h);

// Print this many layers of the raised legend in the BODY colour before
// swapping. Changing filament exactly at the legend base means the nozzle
// resumes, oozing and unpurged, straight onto the layer that bonds the legend
// to the top face -- and then drags across a finished surface. Getting a
// couple of layers down first gives the swap something to land on.
//
// Cost: the bottom of each letter stays body-coloured, visible from an angle.
// Raise it if the top face still picks up ooze, lower it for a cleaner edge.
legend_swap_layers = 2;

// The swap height depends on which layer height the legend is printed at:
// layer_h_fine for a split print, layer_h for a single-resolution one.
// How far above the top face the swap happens. Defaults to legend_swap_layers
// of artwork in the body colour, but a stamp wants it at the ENGRAVING FLOOR
// (height - depth) instead: then the raised surface prints in the new colour
// while the sunk features keep the body colour, so they read as colour rather
// than only as shadow. Pass swap_h to say so.
function swap_offset(swap_h, lh) =
  is_undef(swap_h) ? legend_swap_layers * lh : swap_h;

function legend_swap_z(p = undef, swap_h = undef) =
  kh(p) + swap_offset(swap_h, layer_h_fine);
function swap_layer_raised(p = undef, swap_h = undef) =
  cura_layer_at(kh(p) + swap_offset(swap_h, layer_h));  // key-up, raised
function swap_layer_recessed()        = cura_layer_at(legend_h); // top-down, recessed

// [name, FRONT height, BACK height, top y-shift]
//
// Front and back are the heights of the top face's near and far edges -- the
// two numbers you get off a real cap with calipers. They are measured at the
// nominal top plate; because the cap tapers, the real outer edge sits a little
// outside that and so lands ~0.04mm lower than the front figure. Below a fifth
// of a layer, so not worth solving for. Overall height and tilt
// are derived from them, so matching a keyboard is a matter of measuring two
// edges rather than guessing an angle.
//
// "uni" is measured off the caps being replaced. r1..r4 are OEM-ish sculpting;
// starting points, not spec. Reassign the whole table after the include to add
// your own rows.
key_rows = [
  //        front  back  y-shift
  ["uni",     9.6, 10.9,  0.0],
  ["r1",     10.2, 11.8, -0.3],
  ["r2",      9.8, 11.2,  0.3],
  ["r3",      9.6, 10.9,  0.5],
  ["r4",     10.0, 11.6,  0.7],
];

/* --------------------------------------------------------------- accessors */

// search() returns [[]] when a name is not found, so the miss has to be tested
// with is_num() -- len() on that is 1 and would look like a hit.
function krow(p = undef) =
  let(name = is_undef(p) ? key_profile : p, i = search([name], key_rows)[0])
  is_num(i) ? key_rows[i]
            : assert(false, str("no profile named \"", name, "\" in key_rows"));

function kfront(p = undef) = krow(p)[1];
function kback(p = undef)  = krow(p)[2];
function kshift(p = undef) = krow(p)[3];

// Half the top face's depth -- the lever arm the tilt turns through. The top
// plate is rotated about its own centre, so an edge rises by half_depth*sin.
function ktop_half() = (kd() - 2 * key_top_inset) / 2;

// Height at the centre of the top face, and the tilt that puts the two edges
// where the table asks. Everything downstream still works in height + tilt.
function kh(p = undef) = (kfront(p) + kback(p)) / 2;
function ktilt(p = undef) =
  let(rise = (kback(p) - kfront(p)) / 2, arm = ktop_half())
  assert(abs(rise) <= arm,
         str("profile \"", is_undef(p) ? key_profile : p, "\" asks for a ",
             kback(p) - kfront(p), "mm rise across a ", 2 * arm,
             "mm face, which is past vertical"))
  asin(rise / arm);

function kw(u = undef) = (is_undef(u) ? key_units : u) * key_pitch - key_gap;
function kd()          = key_pitch - key_gap;

// Effective dish depth -- "flat" contributes nothing.
function kdish() = key_dish == "flat" ? 0 : key_dish_depth;

// Height of the hollow interior. Measured from the FRONT edge -- the lowest
// point of the raked face -- so the cap is solid from key_roof below that all
// the way up. Otherwise the angle cut slices into the cavity and opens gaps
// along the top face.
function kcav(p = undef) = kfront(p) - key_roof - kdish();

// Two-resolution printing: the cap is sliced in two halves with different
// layer heights and the gcode spliced. The split sits between the roof (where
// the cavity closes) and the top face, so the fast half carries the roof
// bridge and the fine half is only top surface and legend. It must land
// exactly on the coarse layer grid or the halves will not meet.
// The split has to satisfy TWO grids at once:
//   - the coarse half's grid, first_layer + n*layer_height, or the halves do
//     not meet and prusa/splice.py refuses to join them;
//   - the fine half's grid, so the legend base lands exactly on a layer
//     boundary and the filament change is not a fraction of a layer early.
// Of the heights that satisfy both and sit between the roof and the top face,
// take the highest -- that is the least time spent printing slowly.
layer_h_fast  = 0.28;   // layer_height of prusa/keycap-fast.ini
layer_h_first = 0.2;    // first_layer_height of the same profile
layer_h_fine  = 0.1;    // layer_height of prusa/keycap-upper.ini

function coarse_z(n) = layer_h_first + layer_h_fast * n;
function whole_fine(d) = abs(d/layer_h_fine - round(d/layer_h_fine)) < 1e-6;

// How many coarse layers may land on the visible top face before the print
// switches to fine. 1 keeps the switch late -- little is printed slowly --
// while leaving a single coarse layer where you can see it. 0 switches before
// the face begins at all.
split_coarse_layers = 0;

// Measured from the FRONT edge of the top face, not the cap's mid height. On
// a tilted cap those differ by the whole rake: measuring from the middle put
// the split at 10.0 when the face already began at 9.6, so two coarse layers
// landed on the surface before the fine section started.
key_coarse_grid = [for (n = [0 : 1 : 400])
                     if (coarse_z(n) < kback())
                       round(coarse_z(n) * 1e5) / 1e5];

// How many grid heights sit at or below the front edge. The one just under it
// is index (that - 1), so split_coarse_layers counts up from there: 0 switches
// before the rake starts, 1 allows a single coarse layer on it, and so on.
function n_below_front() =
  len([for (z = key_coarse_grid) if (z <= kfront() + 1e-9) z]);

key_split_z =
  let(i = min(max(n_below_front() - 1 + split_coarse_layers, 0),
              len(key_coarse_grid) - 1))
  len(key_coarse_grid) > 0 ? key_coarse_grid[i] : kcav();

/* -------------------------------------------------------------- primitives */

// 2D rounded rectangle, centred.
module key_plate(w, d, r) {
  offset(r = r)
  square([max(w - 2*r, 0.01), max(d - 2*r, 0.01)], center = true);
}

// Tapered, rounded, optionally tilted shell form -- base plate hulled to top.
module key_form(w, d, h, inset, rb, rt, tilt, shift) {
  e = 0.01;
  hull() {
    linear_extrude(e) key_plate(w, d, rb);

    translate([0, shift, h - e])
    rotate([tilt, 0, 0])
    linear_extrude(e) key_plate(w - 2*inset, d - 2*inset, rt);
  }
}

// TRANSFORM: puts children on the top face -- origin at its centre, +Z along
// its normal. Use for 3D toppers, legend extrusions, anything surface-mounted.
module key_top(u = undef, p = undef) {
  translate([0, kshift(p), kh(p)])
  rotate([ktilt(p), 0, 0])
  children();
}

/* ------------------------------------------------------------------- parts */

// The cap is built STRAIGHT, to the full back height, and the rake is cut off
// afterwards by key_angle_cut(). Tilting the top plate inside the hull instead
// skews the side walls and leaves a visible ledge behind the artwork -- the
// "backdrop" on the first printed set.
module key_outer(u = undef, p = undef) {
  key_form(kw(u), kd(), kback(p),
           key_top_inset, key_r_base, key_r_top, 0, kshift(p));
}

// Everything above the raked plane. Subtracted from the cap to form the angled
// top face. The plane passes through the top face's front edge at kfront and
// its back edge at kback, so those two measurements land exactly.
module key_angle_cut(u = undef, p = undef) {
  if (kback(p) != kfront(p))
    translate([0, kshift(p), kh(p)])
    rotate([ktilt(p), 0, 0])
    translate([-kw(u), -kd() * 2, 0])
    cube([kw(u) * 2, kd() * 4, kback(p) * 2]);
}

// The hollow. Sunk by rerr so its floor never lands on the cap's own base
// plane -- coincident faces are what make the preview flicker.
module key_cavity(u = undef, p = undef) {
  hc = kcav(p);
  s  = hc / kback(p);  // scale insets with height so walls stay parallel

  // Straight, like the outer -- the rake is cut afterwards. A tilted cavity
  // would leave the solid region wedge-shaped and the roof thickness varying
  // across the face.
  translate([0, 0, -rerr])
  key_form(kw(u) - 2*key_wall, kd() - 2*key_wall, hc + rerr,
           key_top_inset * s,
           max(key_r_base - key_wall, 0.4), max(key_r_top - key_wall, 0.4),
           0, kshift(p) * s);
}

module key_dish_cut(u = undef, p = undef) {
  tw = kw(u) - 2*key_top_inset;
  td = kd()  - 2*key_top_inset;
  c  = min(tw, td);                              // scoop across the short side
  r  = (c*c) / (8*key_dish_depth) + key_dish_depth/2;   // sagitta -> radius

  if (key_dish != "flat")
    key_top(u, p)
    translate([0, 0, r - key_dish_depth])
    if (key_dish == "sph")  sphere(r = r);
    else if (tw >= td)      rotate([0, 90, 0]) cylinder(r = r, h = tw + 10, center = true);
    else                    rotate([90, 0, 0])  cylinder(r = r, h = td + 10, center = true);
}

// The post the switch stem pushes into. Sunk by rerr so its floor never lands
// on the cap's base plane.
//
// "outemu": a rectangular column sized to sit inside the stem's collar, using
// the same expression as outemu_connector() -- inner reference less two wall
// thicknesses less tolerance. What survives the cross cut is four corner
// pillars, and those are what grip.
// "mx": a plain round post, correct for a stem that is a bare cross.
module stem_footprint(tol = undef) {
  t = is_undef(tol) ? stem_tol : tol;

  if (stem_style == "outemu")
    square([ou_out_w - (ou_wall * 2) - t,
            ou_out_d - (ou_wall * 2) - t], center = true);
  else
    circle(d = stem_d);
}

module stem_post(h) {
  translate([0, 0, -rerr])
  linear_extrude(h + rerr)
  stem_footprint();
}

// Clearance for the switch's raised border. Cut as a FRAME, not a solid
// pocket: the border surrounds a well that the stem sits in, and the cap's
// post descends into that well to reach the cross. A solid pocket would sever
// the post from the cap's base and leave it starting in mid-air, and would
// also imply a border no keycap could reach through.
//
// The opening left for the post is stem_d wide, so the post keeps full support
// down to the cap's base and the socket depth is unaffected.
module stem_shroud() {
  if (shroud_w > 0 && shroud_d > 0 && shroud_h > 0)
    translate([0, 0, -rerr])
    linear_extrude(shroud_h + rerr)
    difference() {
      square([shroud_w + shroud_tol, shroud_d + shroud_tol], center = true);
      // The SAME footprint as the post, shrunk a hair. It has to match the
      // post's shape or the pocket clips its corners; and it has to be a hair
      // inside, because coincident walls in a difference are degenerate.
      offset(delta = -rerr) stem_footprint();
    }
}

// The cross void. MUST be subtracted from the post AND the ribs together --
// the ribs cross the stem axis, so cutting the post alone lets them refill
// the slots.
// On "outemu" the cross is cut CLEAN THROUGH the post, as outemu_connector()
// does, rather than to a fixed depth. The stem is taller than any sensible
// socket, so a part-depth cut bottoms out on the cross and holds the cap off
// the switch -- which is what a 4mm socket was doing here.
// `depth` must stop at the cavity roof. It is subtracted from the WHOLE cap,
// not just the post, so an over-long cut punches a cross-shaped hole clean
// through the top face -- which it did, for every outemu key, until now.
module stem_socket(tol = undef, depth = undef) {
  t     = is_undef(tol) ? stem_tol : tol;
  depth = !is_undef(depth) ? depth
        : (stem_style == "outemu" ? kcav() : stem_depth);

  translate([0, 0, -rerr])
  linear_extrude(depth + rerr) {
    square([stem_cross_w + stem_tol_len, stem_cross_d + t], center = true);
    square([stem_cross_d + t, stem_cross_w + stem_tol_len], center = true);
  }
}

module mx_stem(h) {
  difference() {
    stem_post(h);
    stem_socket();
  }
}

module key_rib_walls(u = undef, p = undef) {
  translate([0, 0, -rerr])
  linear_extrude(kh(p)) {
    square([kw(u), key_rib_w], center = true);
    square([key_rib_w, kd()], center = true);
  }
}

/* -------------------------------------------------------------- assemblies */

// One layer of material joining the stem to the cap wall, so the stem is not
// a pair of isolated islands on the plate. Clipped to the cavity so it cannot
// poke outside, and the cross socket is cut back out of it so the stem can
// still receive a switch even if the tabs are only partly cleaned away.
// How wide a tab actually meets the post, per axis. Two ways it can: past the
// end of the cross arm, or in the strips either side of it. The socket is cut
// out of the tabs, so whichever is wider is the real join.
function stem_post_half(axis) =
  stem_style == "outemu"
    ? (axis == 0 ? ou_out_w - 2 * ou_wall - stem_tol
                 : ou_out_d - 2 * ou_wall - stem_tol) / 2
    : stem_d / 2;

function stem_tab_contact(axis) =
  max(stem_post_half(axis) - (stem_cross_w + stem_tol_len) / 2,     // past the tip
      stem_tab_w / 2 - (stem_cross_d + stem_tol) / 2);              // beside the arm

module stem_tabs(u = undef, p = undef) {
  // On the Outemu mount the cross arm is LONGER than the post is deep, so a
  // front-back tab never reaches past the arm's tip and touches only through
  // 0.30mm strips beside it -- under an extrusion width. Emitting it anyway
  // just produces a loose bar to trim. Each stem bracket still gets its own
  // left-right tab, which is what does the anchoring.
  if (stem_tabs && stem_tab_h > 0)
    difference() {
      intersection() {
        key_cavity(u, p);

        translate([0, 0, -rerr])
        linear_extrude(stem_tab_h + rerr) {
          if (stem_tab_contact(0) >= stem_tab_min)
            square([kw(u), stem_tab_w], center = true);
          if (stem_tab_contact(1) >= stem_tab_min)
            square([stem_tab_w, kd()], center = true);
        }
      }

      stem_socket();
    }
}

// Everything inside the cap is defined by ABSENCE: take the hollow, then put
// back the post and the ribs by subtracting them from it. Carving one void
// means the post and ribs merge into the walls and roof through real overlap,
// instead of being separate solids that just happen to touch -- touching
// solids give you coincident faces, which is what flickers in preview.
module key_void(u = undef, p = undef) {
  difference() {
    key_cavity(u, p);
    stem_post(kh(p));
    if (key_ribs) key_rib_walls(u, p);
  }
}

// The base key. Children (3D) are unioned onto the top face -- pair with
// key_dish = "flat" so a topper meets a flat surface.
module keycap(u = undef, p = undef) {
  difference() {
    key_outer(u, p);
    key_void(u, p);
    key_angle_cut(u, p);
    key_dish_cut(u, p);
    stem_socket(depth = kcav(p));  // cut last, so nothing grows back into it
    stem_shroud();
  }

  stem_tabs(u, p);

  if ($children > 0) key_top(u, p) children();
}

// Legends are deliberately a flat-top feature. A filament swap needs the whole
// legend to sit in one flat band of layers, which a scooped top cannot give.
module key_legend_check() {
  assert(key_dish == "flat",
         "legends need key_dish = \"flat\" -- a scooped top has no single swap layer");
  assert(legend_h < key_roof,
         "legend_h must be less than key_roof, or the legend breaks into the cavity");
}

// The 2D legend, clipped to the usable top face. Clipping in 2D matters: it
// resolves to a single polygon at compile time, so neither the body nor the
// inlay ends up containing a 3D intersection. OpenSCAD's PREVIEW cannot render
// an intersection that shares space with a difference -- it draws the
// intersection's first operand unclipped, hiding whatever is behind it. F6 is
// fine either way, but F5 would be unusable.
module key_legend_2d(u = undef, p = undef, gap = 0) {
  intersection() {
    offset(delta = gap) children();
    key_plate(kw(u) - 2*key_top_inset, kd() - 2*key_top_inset, key_r_top);
  }
}

// Cap with the legend cavity removed -- the body-colour STL. One difference.
module keycap_body(u = undef, p = undef, gap = undef) {
  key_legend_check();
  echo(str("legend recess ", legend_h, "mm = ", legend_layers,
           " layers at ", layer_h, "mm -- Cura FilamentChange > Layer = ",
           swap_layer_recessed()));

  difference() {
    keycap(u, p);

    key_top(u, p)
    translate([0, 0, -legend_h])
    linear_extrude(legend_h + 10)          // overshoot, so the cut breaks through
    key_legend_2d(u, p, is_undef(gap) ? legend_gap : gap) children();
  }
}

// The matching plug -- the swap-colour STL. A plain extrusion, no CSG at all.
module keycap_inlay(u = undef, p = undef) {
  key_legend_check();

  key_top(u, p)
  translate([0, 0, -legend_h])
  linear_extrude(legend_h)
  key_legend_2d(u, p, 0) children();
}

// Where every interesting layer falls, for a key-up print. The zones fall out
// of the geometry: the cap is a thin shell until the roof closes over the
// cavity, so everything below that is walls and air -- print it fast. From the
// roof up it is solid top surface and legend, which is the only part anyone
// looks at.
module key_print_plan(u = undef, p = undef, art_h = undef, swap_h = undef) {
  ah   = is_undef(art_h) ? legend_h : art_h;   // 3D toppers pass their height
  assert(key_split_z > kcav(p),
         "the split lands below the cavity roof -- the fast half would have to bridge it. Lower split_coarse_layers or raise the cap.");
  if (!whole_fine(kh(p) - key_split_z))
    echo(str("NOTE: the artwork base does not land on a fine layer boundary, ",
             "so a filament change there would be a fraction of a layer off. ",
             "Harmless while the change is off; re-check before enabling it."));
  assert(swap_offset(swap_h, layer_h_fine) < ah,
         "legend_swap_layers eats the whole artwork at layer_h_fine -- lower it or make the artwork taller");
  assert(swap_offset(swap_h, layer_h) < ah,
         "legend_swap_layers eats the whole artwork at layer_h -- lower it or make the artwork taller");
  h    = kh(p);
  roof = kcav(p);                       // z where the roof starts closing
  lr   = cura_layer_at(roof);
  lh   = cura_layer_at(h);  // top face completes here
  // Upper bound: on a tilted cap the artwork's back corner is the high point,
  // so measure from the back edge rather than the centre height.
  lt   = cura_layer_at(kback(p) + ah);

  echo(str("--- print plan: key-up, ", layer_h, "mm layers, ", lt, " layers total ---"));
  echo(str("  0.00 - ", roof, "mm   shell and cavity, mostly air  -- FAST"));
  echo(str("  ", roof, " - ", h, "mm   roof bridge and top face     -- SLOW + ironing"));
  echo(str("  ", h, " - ", kback(p) + ah, "mm   raised artwork (back edge)  -- SLOW"));
  echo(str("  split at ", key_split_z, "mm = ",
           round((key_split_z - layer_h_first) / layer_h_fast) + 1,
           " coarse layers -- fast half below, fine half above"));
  echo(str("  Cura ChangeAtZ      > Change Layer = ", lr, "   (drop speed here)"));
  echo(str("  colour change at Z", legend_swap_z(p, swap_h), " = ",
           swap_offset(swap_h, layer_h_fine), "mm into the artwork"));
  echo(str("  Cura FilamentChange > Layer        = ", swap_layer_raised(p, swap_h),
           "   (single-resolution print)"));
}

// SINGLE-NOZZLE, PRINTED KEY-UP (stem down, no key_print()).
//
// The legend stands proud of the top face by legend_h, so every layer above
// the top face contains the legend and nothing else -- one filament change at
// that layer gives you raised letters in a second colour. The letters print
// onto the finished top face, so they are fully supported; the only bridging
// is the roof over the cavity, which the ribs cut into four short spans.
//
// Takes the same 2D children as keycap_body(): text, imported SVG, polygons.
module keycap_raised(u = undef, p = undef) {
  assert(key_dish == "flat",
         "a raised legend needs key_dish = \"flat\" -- a scooped top has no single swap layer");

  if (!on_layer_grid(kh(p)))
    echo(str("WARNING: key height ", kh(p), " is not a whole number of ",
             layer_h, "mm layers -- the swap will land mid-layer. ",
             "Adjust the profile height or layer_h."));

  key_print_plan(u, p);

  keycap(u, p);

  // Sunk by rerr so the legend overlaps into the cap instead of sharing a
  // face with it.
  key_top(u, p)
  translate([0, 0, -rerr])
  linear_extrude(legend_h + rerr)
  key_legend_2d(u, p, 0) children();
}

/* ----------------------------------------------------------------- helpers */

// OpenSCAD imports SVG user units as points, so a 240-unit viewBox arrives
// 240*25.4/72 = 84.67mm wide. Measured, not assumed.
svg_unit = 25.4 / 72;

// A two-level stamp: a raised silhouette with its features engraved into it.
// Both SVGs come from art/stamp.py and share one coordinate frame, so they
// take the same scale and stay registered -- which is why `px` (the pixel
// size stamp.py reports) is needed rather than resizing each to fit.
//
// Authored so z=0 is the cap's top face, like key_heightmap(), so it can be
// used directly as "3d" artwork. `height` is the raised body; `depth` is how
// far the features sink into it.
//
// Prefer this to a height map when the artwork is graphic rather than
// sculptural: every feature becomes a full-depth step instead of a gradient
// the nozzle has to approximate, which reads far better at keycap scale.
// `grow` widens every engraved stroke by this much per side, in mm. Do it here
// rather than by dilating the mask in art/stamp.py: growing in pixel space
// pushes staircase boundaries into each other and the difference below comes
// out non-manifold. offset() is exact and cannot.
//
// `edge_gap` keeps the engraving off the silhouette's own outline, so their
// walls never coincide -- which would be degenerate in a difference.
module key_stamp(body, detail, px, size = 12, height = 1.2, depth = 0.5,
                 grow = 0, edge_gap = 0.15) {
  assert(depth < height,
         "the engraving is deeper than the stamp is thick -- it would cut right through");

  w = px[0] * svg_unit;
  h = px[1] * svg_unit;
  s = size / w;

  module art(file) {
    scale([s, s]) translate([-w / 2, -h / 2]) import(file);
  }

  difference() {
    translate([0, 0, -rerr]) linear_extrude(height + rerr) art(body);

    translate([0, 0, height - depth])
    linear_extrude(depth + rerr)
    intersection() {
      offset(delta = grow) art(detail);
      offset(delta = -edge_gap) art(body);
    }
  }
}

// Raised relief from a height map PNG, for artwork too organic to express as
// a flat legend. Generate the map with art/heightmap.py, which encodes a
// silhouette dome plus luminance detail.
//
// Authored so z=0 is the cap's top face: the map's flat floor sits BELOW that,
// buried inside the roof, and only the relief stands proud. That means it can
// be used directly as 3D artwork -- keycap() places it on the top face and the
// floor disappears into the cap.
//
// `base` must match the floor heightmap.py reported. `relief` is how far the
// tallest point rises above the top face. `bury` sinks the whole thing a
// little further so the flat background plane sits inside the cap rather than
// meeting its surface, which would leave a faint seam around the artwork.
// (Not named `floor` -- that would shadow OpenSCAD's built-in function.)
module key_heightmap(file, size = 12, relief = 1.5, base = 0.18, bury = 0.08) {
  total = relief / (1 - base);           // full 0..255 span, in mm
  assert(total * base + bury < key_roof,
         "the height map's buried base is thicker than key_roof, so it would break into the cavity -- lower `base` or raise key_roof");

  translate([0, 0, -(total * base) - bury])
  resize([size, size, total])            // surface() spans n-1 units, z 0..100
  surface(file = file, center = true, invert = false);
}

// Centred 2D artwork from an SVG, scaled to `size` wide with aspect kept.
// Anything OpenSCAD can import as 2D works the same way; this just saves
// having to centre and scale it by hand.
module key_svg(file, size = 10) {
  resize([size, 0], auto = true)
  import(file, center = true);
}

// Centred 2D text sized for a keycap top.
module key_text(txt, size = 6, font = "Liberation Sans:style=Bold", spacing = 1) {
  text(txt, size = size, font = font, spacing = spacing,
       halign = "center", valign = "center");
}

// TRANSFORM: keeps only what is below z, for the fast half of a split print.
module key_below(z = undef) {
  zz = is_undef(z) ? key_split_z : z;
  intersection() {
    children();
    translate([-100, -100, zz - 200]) cube([200, 200, 200]);
  }
}

// TRANSFORM: keeps only what is above z, dropped to the bed so it slices as a
// standalone object. The splicer shifts it back up by the same z.
module key_above(z = undef) {
  zz = is_undef(z) ? key_split_z : z;
  translate([0, 0, -zz])
  intersection() {
    children();
    translate([-100, -100, zz]) cube([200, 200, 200]);
  }
}

// TRANSFORM: lays the top face flat on the bed -- how you print for a clean
// top surface and for a legend swap on the first few layers. Apply to the
// body and the inlay identically and they stay registered.
module key_print(u = undef, p = undef) {
  rotate([180 - ktilt(p), 0, 0])
  translate([0, -kshift(p), -kh(p)])
  children();
}

// Print-first tolerance check: a stub cap that is just the stem and a collar.
// Costs a few minutes of filament -- push it onto a switch, adjust stem_tol,
// repeat, and only then commit to a full set.
module stem_test(h = 8, tol = undef) {
  pad = max(shroud_w, ou_collar_w) + shroud_tol + 2;

  difference() {
    union() {
      translate([0, 0, -rerr])
      linear_extrude(h + rerr)
      offset(r = key_wall) stem_footprint(tol);

      linear_extrude(1.2) square([pad, pad * 0.8], center = true);   // base
    }

    stem_socket(tol);
    stem_shroud();
  }
}

// A strip of mounts at stepping tolerances, each labelled. One short print
// finds the fit instead of guessing a level at a time -- which is what we did
// twice, at 0.1 and again at 0.4.
//
// Push each onto a switch: the one that seats fully and holds without needing
// force is the value to put in stem_tol.
module stem_gauge(tols = [0.2, 0.3, 0.4, 0.5, 0.6], h = 8) {
  pad = max(shroud_w, ou_collar_w) + shroud_tol + 2;
  step = pad + 3;

  for (i = [0 : len(tols) - 1])
    translate([i * step, 0, 0]) {
      stem_test(h, tols[i]);

      translate([0, -pad * 0.4 - 2.6, 0])
      linear_extrude(1.2)
      text(str(tols[i]), size = 3.4, halign = "center", valign = "center",
           font = "Liberation Sans:style=Bold");
    }
}

// Two-tone render so you can eyeball body + inlay together.
//
// LOOK AT THIS, DO NOT EXPORT IT. Body and inlay are two colours of one solid,
// so a single STL of them unions straight back into a blank cap -- the legend
// vanishes. Export keycap_body() and keycap_inlay() as separate STLs.
//
// preview_gap only exists to keep the two parts' shared walls from landing on
// exactly the same plane, which is what makes OpenSCAD's preview flicker. The
// real parts still meet face-to-face at legend_gap.
preview_gap = 0.06;

module key_preview(u = undef, p = undef) {
  color("#2F3136") keycap_body(u, p, preview_gap) children();
  color("#E0A33E") keycap_inlay(u, p)              children();
}
