include <../support/vars.scad>
include <../support/in_to_mm.scad>

card = [45, 70];
wall = wall_size("thin");
wall_h = card.x / 2;
card_depth = 5.85/18; // 5.85mm = 18 cards

// full_width ~40

slots = [
  6, // Starter Dragons
  36, // Artisan Dragons
  36, // Fancy Dragons
  18, // Gold Enchantments
  18, // Purple Enchantments
  7, // Companion Dragons
];
card_tol = 2; // Extra cards per slot

function sum(v, i=0, r=0) = i < len(v) ? sum(v, i+1, r+v[i]) : r;
// function add(array, index, value) = value + sum(array, index);

function slot(cards) = (cards+card_tol) * card_depth;

// Card slot tray with dividers
module card_slot_tray() {
  base_length = wall + sum([for (i = [0:len(slots)-1]) slot(slots[i]) + wall]);
  base_width = card.y;
  base_thickness = wall;
  divider_height = wall_h;

  // Base
  cube([base_length, base_width, base_thickness]);

  // Dividers
  // Build positions array using cumulative sum
  positions = [0, for (i = [0:len(slots)])
    sum([for (j = [0:i-1]) slot(slots[j]) + wall])
  ];
  for (i = [0:len(positions)-1]) {
    translate([positions[i], 0, 0])
      cube([wall, base_width, divider_height]);
  }
}

card_slot_tray();

// 18+18+36+36+6+7
