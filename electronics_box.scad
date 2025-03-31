include <support/vars.scad>
include <support/in_to_mm.scad>
include <support/roundedcube.scad>

size_in_inches = [
  5,
  2,
  1,
];

wall = wall_size("paper");

w = in_to_mm(size_in_inches[0]);
d = in_to_mm(size_in_inches[1]);
h = in_to_mm(size_in_inches[2]);

difference() {
  roundedcube([w + wall*2, d + wall*2, h + wall - rerr], radius=2);

  translate([wall, wall, wall])
  roundedcube([w, d, h+5], radius=2);
}
