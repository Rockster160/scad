// 41 x 63
// Ripples: 12mm tall (tight)
// Rites: 16mm tall (tight)

/* ============ TUNABLES ============ */

// Slip-fit for the deck inside its well. Sized for draft prints
// (0.3 mm layers / 0.6 mm nozzle).
tol     = 0.6;
// Lid skirt clearance over the tray exterior. Drop to 0.25 on a tuned
// printer if the lid feels loose.
lid_tol = 0.4;
// Finger notch semicircle radius.
dip_r     = 8;   // half-width of the floor bite

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

card_w    = 41;     // short edge
card_l    = 63;     // long edge
ripples_h = 12;     // measured pressed deck height
rites_h   = 16;     // measured pressed deck height

// Card decks already given as measured-tight heights, so squish is
// baked in. Knob is here in case sleeves or extra cards change things.
card_squish = 1.0;

/* ============ BOX GEOMETRY ============ */

wall      = 1.2;
divider   = 1.2;
floor_t   = 1.4;
lid_t     = 1.4;
lid_skirt = 6;
corner_r  = 2;
finger_r  = 14;   // semicircular cut for thumb-and-finger card pickup

// Two wells side-by-side along the short edge.
// Both wells share the deeper of the two heights for a flat top.
well_w = card_w + 2 * tol;
well_l = card_l + 2 * tol;
well_h = max(ripples_h, rites_h) * card_squish + tol;

inner_w = 2 * well_w + divider;
inner_l = well_l;
outer_w = inner_w + 2 * wall;
outer_l = inner_l + 2 * wall;
tray_h  = floor_t + well_h;

/* ============ HELPERS ============ */

module rounded_block(w, l, h, r = 2) {
  hull() for (x = [r, w - r], y = [r, l - r])
    translate([x, y, 0]) cylinder(r = r, h = h, $fn = 32);
}

// Tombstone slot: full-height cut so a card stuck to the bottom of
// the deck can still be slid up and out. dir = +1 for +Y wall, -1 for
// -Y wall.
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

// Small floor bite directly under a ±Y wall notch — lets a fingertip
// slip below the flat card stack so the bottom card comes up with
// the rest. dir = +1 for +Y wall, -1 for -Y wall.
module finger_dip_y(x, dir) {
  y_edge  = (dir > 0) ? outer_l + 0.1 : -0.1;
  y_inner = (dir > 0) ? outer_l - wall : wall;
  translate([0, 0, -0.1])
    linear_extrude(height = floor_t + 0.2)
      hull() {
        translate([x - dip_r, min(y_edge, y_inner)])
          square([2 * dip_r, abs(y_edge - y_inner)]);
        translate([x, y_inner])
          circle(r = dip_r, $fn = 32);
      }
}

/* ============ PARTS ============ */

module cards_tray() {
  difference() {
    rounded_block(outer_w, outer_l, tray_h, r = corner_r);

    // Two rectangular wells.
    for (i = [0 : 1]) {
      cx = wall + i * (well_w + divider);
      cy = wall;
      translate([cx, cy, floor_t])
        cube([well_w, well_l, well_h + 0.1]);
    }

    // Wall notch over the center of each well on both long edges,
    // plus a tiny floor dip at the base of each opening so a finger
    // can slip under the flat stack.
    for (i = [0 : 1]) {
      cx = wall + i * (well_w + divider) + well_w / 2;
      finger_notch_y(cx, +1);
      finger_notch_y(cx, -1);
      finger_dip_y(cx, +1);
      finger_dip_y(cx, -1);
    }
  }
}

module cards_lid() {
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

if      (part == "tray") cards_tray();
else if (part == "lid")  cards_lid();
