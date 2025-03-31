// TODO: Use lower/tapered connection points to leave room for glue

// include <../support/vars.scad>
// include <../support/scale_to.scad>
// use <../support/arc.scad>
// use <../support/polyround.scad>
use <../support/in_to_mm.scad>
// use <../support/infill_diamonds.scad>
// use <../soda_can.scad>

$fn=60;

wall = 1;
wall_height = in_to_mm(2);
can_w = in_to_mm(2.6);
padding = 1;
fridge_d = in_to_mm(11.5);

rack_d = fridge_d;
rack_w = (can_w + padding)*2 + (wall*3);
precurve_d = rack_d-can_w - wall - padding;

% translate([0, 0, -1]) square([rack_w, rack_d]);

for (i = [0 : 2]) {
  translate([((can_w + wall + padding) * i), 0, 0]) cube([wall, rack_d - wall - can_w - padding, wall_height]);
}

linear_extrude(wall_height)
translate([rack_w/2, precurve_d, 0])
difference() {
  circle(r=rack_w/2);
  circle(r=rack_w/2 - wall);

  translate([0, -rack_w/2, 0])
  square([rack_w, rack_w], center=true);
}

linear_extrude(wall)
translate([rack_w/2, precurve_d, 0])
circle(r=rack_w/2);
cube([rack_w, precurve_d, wall]);

// translate([rack_w/2, rack_d-can_w/2 - wall - padding, 0]) circle(r=can_w/2);
// translate([can_w/2 + wall + padding/2, 0, 0]) circle(r=can_w/2);
