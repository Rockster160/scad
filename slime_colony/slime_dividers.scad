// Internal dividers for slime colony storage container
// Container: 158 x 108 x 27mm
// 4 colors, each with: 30 Droplets, 8 Bigs, 2 Royals
// Grid: 4 columns (colors) × 3 rows (types) = 12 compartments

// Container dimensions
w = 158;
l = 108;
h = 23 + 8 - 4; // 27mm = Base is 23, top is 8, overlap by 4.

// # cube([w, l, h]);

// Wall parameters
wall_base = 15.0;  // total spread at bottom (mm)
wall_top  = 1.0;   // total spread at top (mm)
wall_t    = 1.0;   // shell thickness (mm)

// Y-axis splits (type sections, front to back)
// Droplets: 30 pcs @ 10mm — 3 across, 3 high → 4 rows deep → ~48mm
// Bigs:      8 pcs @ 14mm — 2 across, 2 high → 2 rows deep → ~35mm
// Royals:    2 pcs @ 16mm — 2 across, 1 high → 1 row deep  → ~25mm
y_split_1 = 50;  // end of droplet section
y_split_2 = 85;  // end of big section (royal gets remainder)

// X-axis: 4 equal color columns
x_cols = 4;

// Hollow V-shaped wall — two thin shells that spread apart at the
// base and meet at the top, like a tent/ridge profile.
// length: wall extent along its long axis
// height: wall extent along Z
// base_w / top_w: total wall spread at bottom / top
// t: shell thickness
module sloped_wall(length, height, base_w, top_w, t) {
  // Each shell: hull from its base position to the shared top
  for (side = [-1, 1]) {
    hull() {
      // Bottom edge — offset outward by half the base spread
      translate([0, side * (base_w / 2 - t / 2), 0])
        cube([length, t, 0.01], center = true);
      // Top edge — offset outward by half the top spread
      translate([0, side * (top_w / 2 - t / 2), height])
        cube([length, t, 0.01], center = true);
    }
  }
}

// Color dividers — 3 long walls running front-to-back (along Y)
for (i = [1 : x_cols - 1]) {
  translate([i * w / x_cols, l / 2, 0])
    rotate([0, 0, 90])
    sloped_wall(l, h, wall_base, wall_top, wall_t);
}

// Type dividers — 2 cross walls running left-to-right (along X)
for (y = [y_split_1, y_split_2]) {
  translate([w / 2, y, 0])
    sloped_wall(w, h, wall_base, wall_top, wall_t);
}
