// 76.1 x 76.1 x 2
// 4 types
// Each type:
//   6 Nodes
//   7 Springs
//   1 Well
// Full stack height (14 tiles) 25.5mm (tight)
// + Cavern stack: 16 tiles

include <grid.scad>

/* ============ TUNABLES ============ */

// Tile-to-well slip-fit. Tiles are large; a touch more clearance than
// other components keeps print-warp from binding.
tol      = 0.6;
finger_r = 14;   // slot half-width — room to lift a stack
sleeved  = true;  // size the wells for sleeved tiles

/* ============ COMPONENT DIMENSIONS ============ */
// Hard-coded measurements — do not change. To loosen fit, raise `tol`.

bare_tile_w             = 76.1;   // tile edge length (square)
bare_tile_t             = 2;      // single-tile thickness (nominal)
bare_type_stack_h_tight = 25.5;   // measured pressed height of 14 tiles

// Sleeved measurements. Same as bare until the sleeved tiles are measured.
sleeved_tile_w             = 83;
sleeved_tile_t             = 2.2;
sleeved_type_stack_h_tight = 41;

tile_w             = sleeved ? sleeved_tile_w             : bare_tile_w;
tile_t             = sleeved ? sleeved_tile_t             : bare_tile_t;
type_stack_h_tight = sleeved ? sleeved_type_stack_h_tight : bare_type_stack_h_tight;

// Real tiles overlap slightly when stacked. Squish factor = measured
// / nominal.
tile_squish = type_stack_h_tight / (14 * tile_t);

/* ============ BOX GEOMETRY ============ */

divider = 1.2;

well_w = tile_w + 2 * tol;

// Two wells joined along Y, sharing one divider, inside a single wall.
outer_w = well_w + 2 * wall;
outer_l = 2 * well_w + divider + 2 * wall;

// A full type (14) is taller than one grid layer, so each type splits
// across two boxes: 6 Nodes + Well, then 7 Springs. Cavern splits 8 / 8.
tiles_per_box = floor((lidded_h - floor_t) / (tile_t * tile_squish));
echo(tiles_per_box = tiles_per_box);

/* ============ PARTS ============ */

module tiles_tray() {
  difference() {
    rounded_block(outer_w, outer_l, lidded_h, r = corner_r);
    for (j = [0 : 1])
      translate([wall, wall + j * (well_w + divider), floor_t])
        cube([well_w, well_w, lidded_h]);
    for (j = [0 : 1])
      finger_slot_x(wall + j * (well_w + divider) + well_w / 2, finger_r, well_w, outer_w);
  }
}

module tiles_lid() {
  skirt_lid(outer_w, outer_l);
}

/* ============ RENDER ============ */

// Both print open side up, the lid on its flat top, so neither needs
// support. "both" lays the lid beside the tray along the tray's short
// side to keep the pair compact on the bed.
part = "both";   // "both", "tray" or "lid"
gap  = 5;

if (part == "tray" || part == "both") tiles_tray();
if (part == "lid")                    tiles_lid();
if (part == "both")
  translate([outer_w + gap, 0, 0]) tiles_lid();
