// 25.5mm circle
// 1.8mm deep
// 17 tokens per player
// 4 players

/* ============ TUNABLES ============ */

// Single knob for component fit. Increase if tokens are a tight slide-in.
// Sized for draft prints (0.3 mm layers / 0.6 mm nozzle).
tol     = 0.5;
// Slip-fit clearance between lid skirt and tray exterior. Same draft
// assumption — drop to 0.25 on a tuned printer if the lid feels loose.
lid_tol = 0.4;

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

token_d          = 25.5;   // token diameter
token_t          = 1.8;    // single-token thickness
tokens_per_stack = 17;
num_players      = 4;      // → 4 wells

// Flat rigid discs stack flush — no compression.
token_squish = 1.0;
stack_h      = tokens_per_stack * token_t * token_squish;

/* ============ BOX GEOMETRY ============ */

wall      = 1.2;   // outer shell thickness
divider   = 1.2;   // between-well wall thickness
floor_t   = 1.4;
lid_t     = 1.4;   // closed face of the lid
lid_skirt = 6;     // depth the lid drops over the tray (travel retention)
corner_r  = 2;
finger_r  = 9;     // half-circle finger notch cut into outer wall

// Layout — 4 players → 1×4 row (one well per player, in a strip).
// For a more compact square footprint, swap to cols=2, rows=2.
cols = 4;
rows = 1;

well_r = token_d / 2 + tol;
well_h = stack_h + tol;

inner_w = cols * (2 * well_r) + (cols - 1) * divider;
inner_l = rows * (2 * well_r) + (rows - 1) * divider;
outer_w = inner_w + 2 * wall;
outer_l = inner_l + 2 * wall;
tray_h  = floor_t + well_h;

/* ============ HELPERS ============ */

module rounded_block(w, l, h, r = 2) {
  hull() for (x = [r, w - r], y = [r, l - r])
    translate([x, y, 0]) cylinder(r = r, h = h, $fn = 32);
}

// Finger slot: tombstone-shaped cut through an outer wall along Y.
// Reaches from the well floor up past the rim so the bottom of the
// stack is exposed and slidable out by hand. dir = +1 for +Y wall,
// -1 for -Y wall.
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

/* ============ PARTS ============ */

module tokens_tray() {
  difference() {
    rounded_block(outer_w, outer_l, tray_h, r = corner_r);

    // Cylindrical wells, one per player.
    for (i = [0 : cols - 1], j = [0 : rows - 1]) {
      cx = wall + well_r + i * (2 * well_r + divider);
      cy = wall + well_r + j * (2 * well_r + divider);
      translate([cx, cy, floor_t])
        cylinder(r = well_r, h = well_h + 0.1, $fn = 96);
    }

    // Finger notches on the two long outer walls, one per column.
    for (i = [0 : cols - 1]) {
      cx = wall + well_r + i * (2 * well_r + divider);
      finger_notch_y(cx, +1);
      finger_notch_y(cx, -1);
    }
  }
}

module tokens_lid() {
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

if      (part == "tray") tokens_tray();
else if (part == "lid")  tokens_lid();
