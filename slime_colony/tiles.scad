// 76.1 x 76.1 x 2
// 4 types
// Each type:
//   6 Nodes
//   7 Springs
//   1 Well
// Full stack height (14 tiles) 25.5mm (tight)
// + Cavern stack: 16 tiles

/* ============ TUNABLES ============ */

// Tile-to-well slip-fit. Tiles are large; a touch more clearance than
// other components keeps print-warp from binding. Sized for draft
// prints (0.3 mm layers / 0.6 mm nozzle).
tol     = 0.6;
// Lid skirt over tray exterior. Drop to 0.25 on a tuned printer if
// the lid feels loose.
lid_tol = 0.4;

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

tile_w              = 76.1;   // tile edge length (square)
tile_t              = 2;      // single-tile thickness (nominal)
tiles_per_section   = 8;      // tiles per compartment, flat-stacked
type_stack_h_tight  = 25.5;   // measured pressed height of 14 tiles

// Real tiles overlap slightly when stacked. Squish factor = measured
// / nominal, applied to derived stack height.
tile_squish     = type_stack_h_tight / (14 * tile_t);
section_stack_h = tiles_per_section * tile_t * tile_squish;

/* ============ BOX GEOMETRY ============ */

wall      = 1.2;
divider   = 1.4;
floor_t   = 1.8;
lid_t     = 1.8;
lid_skirt = 8;        // deep skirt for travel grip
corner_r  = 3;
finger_r  = 18;       // generous notch — easy to lift a stack

// Layout — 2 sections per box, tiles flat-stacked. Default 1×2
// matches the original side-by-side orientation; flip to 2×1 for
// a wider/shorter box if it suits the print bed better.
cols = 1;
rows = 2;

well_w = tile_w + 2 * tol;
well_h = section_stack_h + tol;

inner_w = cols * well_w + (cols - 1) * divider;
inner_l = rows * well_w + (rows - 1) * divider;
outer_w = inner_w + 2 * wall;
outer_l = inner_l + 2 * wall;
tray_h  = floor_t + well_h;

// Footprint reminder — at default tol each box is ~79.7 × 158.4 mm,
// 16.97 mm tall (18.77 mm with the lid seated).

/* ============ HELPERS ============ */

module rounded_block(w, l, h, r = 2) {
  hull() for (x = [r, w - r], y = [r, l - r])
    translate([x, y, 0]) cylinder(r = r, h = h, $fn = 32);
}

// Tombstone slot through a ±Y outer wall. Reaches from the well floor
// to past the rim. dir = +1 for +Y wall, -1 for -Y wall.
module finger_notch_y(x, dir) {
  edge_y = (dir > 0) ? outer_l + 0.1 : wall + 0.3;
  translate([x, edge_y, 0])
    rotate([90, 0, 0])
    linear_extrude(height = wall + 0.4)
      union() {
        translate([-finger_r, floor_t])
          square([2 * finger_r, tray_h - floor_t + 0.1]);
        translate([0, tray_h])
          circle(r = finger_r, $fn = 48);
      }
}

// Tombstone slot through a ±X outer wall. dir = +1 for +X wall,
// -1 for -X wall.
module finger_notch_x(y, dir) {
  edge_x = (dir > 0) ? outer_w + 0.1 : wall + 0.3;
  translate([edge_x, y, 0])
    rotate([0, -90, 0])
    linear_extrude(height = wall + 0.4)
      union() {
        translate([floor_t, -finger_r])
          square([tray_h - floor_t + 0.1, 2 * finger_r]);
        translate([tray_h, 0])
          circle(r = finger_r, $fn = 48);
      }
}

/* ============ PARTS ============ */

module tiles_tray() {
  difference() {
    rounded_block(outer_w, outer_l, tray_h, r = corner_r);

    // Square wells for flat-stacked tiles.
    for (i = [0 : cols - 1], j = [0 : rows - 1]) {
      cx = wall + i * (well_w + divider);
      cy = wall + j * (well_w + divider);
      translate([cx, cy, floor_t])
        cube([well_w, well_w, well_h + 0.1]);
    }

    // Finger notches on every outer wall: one per column on ±Y walls,
    // one per row on ±X walls.
    for (i = [0 : cols - 1]) {
      cx = wall + i * (well_w + divider) + well_w / 2;
      finger_notch_y(cx, +1);
      finger_notch_y(cx, -1);
    }
    for (j = [0 : rows - 1]) {
      cy = wall + j * (well_w + divider) + well_w / 2;
      finger_notch_x(cy, +1);
      finger_notch_x(cy, -1);
    }
  }
}

module tiles_lid() {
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

if      (part == "tray") tiles_tray();
else if (part == "lid")  tiles_lid();
