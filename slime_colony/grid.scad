// Shared footprint for the sleeved containers. Every container is one
// cell of a 3×3 grid across the game box floor, two layers deep, so any
// box can sit in any cell and the box above acts as the lid below.

in = 25.4;

game_box_w = 10.125 * in;   // 257.175
game_box_h =  1.875 * in;   //  47.625

grid_cols   = 3;
grid_layers = 2;
// Total clearance per cell, so a full row or stack never binds.
fit_tol     = 0.6;

box_w = game_box_w / grid_cols - fit_tol;     // 85.125
box_h = game_box_h / grid_layers - fit_tol;   // 23.21

wall     = 1.2;
floor_t  = 1.2;
corner_r = 2;

module rounded_block(w, l, h, r = 2) {
  hull() for (x = [r, w - r], y = [r, l - r])
    translate([x, y, 0]) cylinder(r = r, h = h, $fn = 32);
}

// Lids for trays that sit loose rather than filling a cell. The tray is
// cut down by lid_t so tray plus seated lid still fits one grid layer.
lid_tol   = 0.4;   // skirt clearance over the tray exterior
lid_t     = wall;
lid_skirt = 8;     // deep skirt for travel grip
lidded_h  = box_h - lid_t;

module skirt_lid(w, l) {
  difference() {
    rounded_block(w + 2 * (wall + lid_tol), l + 2 * (wall + lid_tol), lid_t + lid_skirt,
                  r = corner_r + 1);
    translate([wall, wall, lid_t])
      rounded_block(w + 2 * lid_tol, l + 2 * lid_tol, lid_skirt + 0.1, r = corner_r + 0.5);
  }
}

// Open-top shell at the grid footprint with a centered ring sized to the
// contents. The gap between ring and shell stays hollow, so the fit
// comes from a thin wall rather than a solid block of plastic.
module grid_box(well_w, well_l) {
  ring_x = (box_w - well_w) / 2;
  ring_y = (box_w - well_l) / 2;
  difference() {
    union() {
      difference() {
        rounded_block(box_w, box_w, box_h, r = corner_r);
        translate([wall, wall, floor_t])
          rounded_block(box_w - 2 * wall, box_w - 2 * wall, box_h, r = corner_r - 1);
      }
      translate([ring_x - wall, ring_y - wall, 0])
        cube([well_w + 2 * wall, well_l + 2 * wall, box_h]);
    }
    translate([ring_x, ring_y, floor_t])
      cube([well_w, well_l, box_h]);
  }
}

// Finger slot: straight-sided cut through a wall and on through the
// floor, ending in a rounded bite slot_dip past the well's edge so a
// fingertip can get under the bottom of the stack.
slot_dip = 6;

// One slot along X, centered on y = 0. w is the box width the slot
// crosses; well is the well's width, which places the inner wall faces.
// The floor is only opened under the well's own wall, so a gap between
// an outer shell and a ring keeps its floor. Cut to the full game box
// height so it clears trays taller than one layer.
module finger_slot_along_x(r, well, w) {
  face = (w - well) / 2;
  for (end = [[0, 0], [w, 180]])
    translate([end[0], 0, 0])
      rotate([0, 0, end[1]]) {
        translate([-0.1, -r, floor_t]) cube([face + 0.1, 2 * r, game_box_h]);
        translate([0, 0, -0.1])
          linear_extrude(height = game_box_h + 1)
            hull() {
              translate([face - wall - 0.1, -r]) square([wall + 0.1, 2 * r]);
              translate([face, 0]) scale([slot_dip / r, 1]) circle(r = r, $fn = 64);
            }
      }
}

// Slot through the ±X walls, centered on y.
module finger_slot_x(y, r, well, w = box_w) {
  translate([0, y, 0]) finger_slot_along_x(r, well, w);
}

// Slot through the ±Y walls, centered on x.
module finger_slot_y(x, r, well, l = box_w) {
  translate([x, 0, 0]) rotate([0, 0, 90]) finger_slot_along_x(r, well, l);
}
