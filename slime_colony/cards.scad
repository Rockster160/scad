// 41 x 63
// Ripples: 12mm tall (tight)
// Rites: 16mm tall (tight)

include <grid.scad>

/* ============ TUNABLES ============ */

// Slip-fit for the deck inside its well.
tol      = 0.6;
finger_r = 14;   // thumb-and-finger pickup on the short edges
sleeved  = true;  // size the wells for sleeved cards

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

bare_card_w    = 41;     // short edge
bare_card_l    = 63;     // long edge
bare_ripples_h = 12;     // measured pressed deck height
bare_rites_h   = 16;     // measured pressed deck height

// Sleeved measurements. Same as bare until the sleeved decks are measured.
sleeved_card_w    = 48;
sleeved_card_l    = 72;
sleeved_ripples_h = 28; // guess
sleeved_rites_h   = 35;

card_w    = sleeved ? sleeved_card_w    : bare_card_w;
card_l    = sleeved ? sleeved_card_l    : bare_card_l;
ripples_h = sleeved ? sleeved_ripples_h : bare_ripples_h;
rites_h   = sleeved ? sleeved_rites_h   : bare_rites_h;

/* ============ BOX GEOMETRY ============ */

divider = 1.2;

well_w = card_w + 2 * tol;
well_l = card_l + 2 * tol;

// One well per deck, side by side along X, sharing one divider, inside
// a single wall.
outer_w = 2 * well_w + divider + 2 * wall;
outer_l = well_l + 2 * wall;

// One grid layer when the decks fit, otherwise as tall as the taller
// deck needs. Tray plus seated lid must still fit inside the game box.
tray_h = max(lidded_h, max(ripples_h, rites_h) + tol + floor_t);
assert(
  tray_h + lid_t <= game_box_h - fit_tol,
  "Decks are too tall for the game box with a lid on"
);

/* ============ PARTS ============ */

module cards_tray() {
  difference() {
    rounded_block(outer_w, outer_l, tray_h, r = corner_r);
    for (i = [0 : 1])
      translate([wall + i * (well_w + divider), wall, floor_t])
        cube([well_w, well_l, tray_h]);
    for (i = [0 : 1])
      finger_slot_y(wall + i * (well_w + divider) + well_w / 2, finger_r, well_l, outer_l);
  }
}

module cards_lid() {
  skirt_lid(outer_w, outer_l);
}

/* ============ RENDER ============ */

// Both print open side up, the lid on its flat top, so neither needs
// support. "both" lays the lid beside the tray along the tray's short
// side to keep the pair compact on the bed.
part = "both";   // "both", "tray" or "lid"
gap  = 5;

if (part == "tray" || part == "both") cards_tray();
if (part == "lid")                    cards_lid();
if (part == "both")
  translate([0, outer_l + gap, 0]) cards_lid();
