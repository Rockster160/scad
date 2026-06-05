// DO NOT PRINT. For reference only!

// 10 1/8" x 10 1/8" x 1 7/8"
// 257.175 mm x 257.175 mm x 47.625 mm
// 5" is taken up on one side by rolled game mats, so we have 5x10x1 7/8" of usable space for storage

// Tokens: 4 sets
// Tiles: 4 stacks of 14 (56) + 16 cavern tiles
// Cards: 2 sets
// Resource cubes: 5 sets of 40 (200 total)
// Slime box: 120x172x33mm (External size, fully enclosed)

/* ============ LAYOUT VISUALIZATION ============ */
// Pulls in each organizer and places it inside the game box so the
// fit can be eyeballed. Trays drawn solid; lids not drawn but their
// closed-face thickness is added to z-positions so stacked items
// land on the lid above, not the tray rim.

use <tokens.scad>
use <tiles.scad>
use <cards.scad>
use <resources.scad>

in = 25.4;

/* ---------- box envelope ---------- */
box_w = 10.125 * in;   // 257.175
box_l = 10.125 * in;   // 257.175
box_h =  1.875 * in;   //  47.625

/* ---------- mats slot reference (one 5"×10" half) ---------- */
mats_w = 5  * in;      // 127
mats_l = 10 * in;      // 254

/* ---------- storage half ---------- */
storage_x0 = mats_w;             // storage begins where mats end
storage_w  = box_w - mats_w;     // 130.175

/* ---------- organizer outer dims (mirror module defaults) ---------- */
// Re-stated locally so this file can place trays without reaching into
// each one's variables. Update if you re-shape a tray.
// Tray height = floor + content + tol. Lid stack-height delta = lid_t
// (the lid skirt slides over the tray exterior; only the closed face
// adds vertical space above the tray rim).
tok_w = 112;    tok_l = 29.5;   tok_h = 32.4;   tok_lid_t = 1.4;
til_w = 237.7;  til_l = 159.2;  til_h = 31.44;  til_lid_t = 1.8;
crd_w = 88.4;   crd_l = 67.2;   crd_h = 17.9;   crd_lid_t = 1.4;
res_w = 124.25; res_l = 68;     res_h = 17.3;   res_lid_t = 1.4;

// Stack-heights (tray + lid). What the next item in a stack rides on.
tok_total = tok_h + tok_lid_t;   // 33.8
til_total = til_h + til_lid_t;   // 33.24
crd_total = crd_h + crd_lid_t;   // 19.3
res_total = res_h + res_lid_t;   // 18.7

/* ============ PLACEMENT ============ */
// Tile tray corner-aligned at the origin. Its 237.7 × 159.2 footprint
// overflows the 127 mm mat slot (covers it entirely along x) and eats
// 110.7 mm into the storage half along x. That's the deal the user
// signed off on.
til_x = 0;
til_y = 0;
til_z = 0;

// The clean region for the small trays is the storage strip past the
// tile tray's y extent: x ∈ [127, 257.175], y ∈ [159.2, 257.175].
// Region is 130.2 wide × 97.98 deep × 47.6 tall.

// Tokens in a 1×4 row across the top of that strip — width 112,
// depth 29.5. Sits flat on the box floor; no stacking.
tok_x = storage_x0;
tok_y = til_l;                 // 159.2, butts against tile tray rim
tok_z = 0;

// Resources on the floor below tokens (further y). Width 124.25 fits
// the 130 mm storage strip; depth 68 fits the remaining 257-188.7 = 68.5
// mm of length. Wall-to-wall in y with ~0.5 mm to spare.
res_x = storage_x0;
res_y = tok_y + tok_l;         // 188.7
res_z = 0;

// Cards stacked on the resources lid. Cards footprint 88.4 × 67.2 is
// fully supported by the resources lid below (124.25 × 68). Z starts
// at res_total = 18.7 so the cards floor sits on the resources lid,
// not the resources rim.
crd_x = storage_x0;
crd_y = res_y;
crd_z = res_total;             // 18.7

// Stack-height sanity:
//   resources + cards = 18.7 + 19.3 = 38.0 mm   ≤ 47.6 ✓
//   tokens alone     = 33.8 mm                  ≤ 47.6 ✓
//   tile tray + lid  = 33.24 mm                 ≤ 47.6 ✓

// Slime box footnote: the slime container (120 × 172 × 33) does not
// share floor with the corner-aligned tile tray — every floor position
// for a 120 × 172 box overlaps the tile tray's 237.7 × 159.2 footprint.
// It belongs in a separate slot in the larger game box (e.g., on top of
// the rolled mats) and is not drawn in this scene.

/* ============ SCENE ============ */

// Box envelope — transparent ghost.
%cube([box_w, box_l, box_h]);

// Visual divider between mats half and storage half.
color("black") translate([mats_w - 0.5, 0, 0]) cube([1, mats_l, box_h]);

// Organizers, color-coded.
color("violet",     0.85) translate([til_x, til_y, til_z]) tiles_tray();
color("lightgreen", 0.95) translate([tok_x, tok_y, tok_z]) tokens_tray();
color("orange",     0.95) translate([res_x, res_y, res_z]) resources_tray();
color("gold",       0.95) translate([crd_x, crd_y, crd_z]) cards_tray();
