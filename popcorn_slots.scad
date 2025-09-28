include <support/vars.scad>
include <support/in_to_mm.scad>
include <support/roundedcube.scad>

wall = wall_size("flimsy");







base = 36.3 + tolerance("loose");
slot_h = 15;
gap = 10;

box_w = (base * 2) + (gap * 1) + (wall * 2);
box_d = (base * 4) + (gap * 3) + (wall * 2);
box_h = slot_h + wall;

difference() {
  roundedcube([box_w, box_d, box_h], radius=2);

  for (row = [0:3]) {
    for (col = [0:1]) {
      x_offset = col * (base + gap);
      y_offset = row * (base + gap);

      translate([wall + (base / 2) + x_offset, wall + (base / 2) + y_offset, wall]) {
        cylinder(h = 15, r = base / 2, $fn = 60);
      }
    }
  }
}
