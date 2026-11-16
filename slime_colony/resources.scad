// 7.75mm cubes
// 40 / type
// 5 types

/* ============ TUNABLES ============ */

// Cube-to-section slip. Bumped from 0.4 to absorb wall over-extrusion
// on draft prints (0.3 mm layers / 0.6 mm nozzle).
tol     = 0.5;
// Lid skirt clearance. Drop to 0.25 on a tuned printer if the lid
// feels loose.
lid_tol = 0.4;

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

cube_size      = 7.75;
cubes_per_type = 40;
num_types      = 5;

// Solid cubes don't compress.
cube_squish = 1.0;

/* ============ BASIN GEOMETRY ============ */

// Match the tile-tray footprint so the basin nests in the same slot.
// Tile tray at wall=1.2, tol=0.6 → 79.7 × 158.4. The basin orients
// with the long axis along X so all five sections share a single
// front edge with a 45° ramp.
basin_w = 158.4;
basin_l = 79.7;

// 45° ramp at the front of every section. The ramp rises from the
// flat floor up to the rim, so cubes pushed forward ride up to rim
// level where they can be picked off the top.
slope_angle = 45;

/* ============ BOX GEOMETRY ============ */

wall      = 1.2;
divider   = 1.2;
floor_t   = 1.4;
lid_t     = wall;
lid_skirt = 6;
corner_r  = 2;

// Layout — 5 sections side-by-side along the long axis. All sections
// share the +Y front where the 45° ramps live.
cols = num_types;
rows = 1;

inner_w = basin_w - 2 * wall;
inner_l = basin_l - 2 * wall;

section_w = (inner_w - (cols - 1) * divider) / cols;
section_l = inner_l;

// well_h sized for loose-poured cubes, not a perfect grid. At 45° the
// ramp eats well_h of section depth; the rest is flat floor. Per
// section volume ≈ 40,700 mm³ at well_h = 20, giving ~31% margin over
// 40 cubes (18,600 mm³) at 60% loose-pack efficiency.
well_h  = 20;
slope_l = well_h * tan(slope_angle);   // 45° → slope_l = well_h

outer_w = basin_w;
outer_l = basin_l;
tray_h  = floor_t + well_h;

/* ============ HELPERS ============ */

module rounded_block(w, l, h, r = 2) {
  hull() for (x = [r, w - r], y = [r, l - r])
    translate([x, y, 0]) cylinder(r = r, h = h, $fn = 32);
}

// Section void — open top, flat floor at the back, 45° ramp rising
// to the rim at the front. Cross-section in Y–Z is the polygon below;
// extruded along X by w.
module section_cutter(w, l, h, slope_l) {
  rotate([90, 0, 90])
    linear_extrude(height = w)
      polygon([
        [0, 0],
        [l - slope_l, 0],
        [l, h],
        [0, h]
      ]);
}

/* ============ PARTS ============ */

module resources_tray() {
  difference() {
    rounded_block(outer_w, outer_l, tray_h, r = corner_r);

    for (i = [0 : cols - 1]) {
      cx = wall + i * (section_w + divider);
      translate([cx, wall, floor_t+0.01])
        section_cutter(section_w, section_l, well_h, slope_l);
    }
  }
}

module resources_lid() {
  lid_outer_w = outer_w + 2 * (wall + lid_tol);
  lid_outer_l = outer_l + 2 * (wall + lid_tol);
  lid_h       = lid_t + lid_skirt;
  difference() {
    rounded_block(lid_outer_w, lid_outer_l, lid_h, r = corner_r + 1);
    translate([wall, wall, lid_t])
      rounded_block(outer_w + 2 * lid_tol, outer_l + 2 * lid_tol,
                    lid_skirt + 0.1, r = corner_r + 0.5);
  }
}

/* ============ RENDER ============ */

part = "tray";   // "tray" or "lid"

if      (part == "tray") resources_tray();
else if (part == "lid")  resources_lid();
