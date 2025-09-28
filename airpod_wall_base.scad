include <support/vars.scad>
include <support/polyround.scad>
include <support/linepath.scad>
include <support/countersink.scad>

$fn = $preview ? 30 : 100;

wall = wall_size("thin");

depth = 26 + tolerance("friction");
height = 48;
back_wall_h = height-10;
curve = 8;
wrap_around = curve;
width = 50;
wall_length = height * 0.7;

module charge_hub() {
  difference() {
    linear_extrude(width)
    path(polyRound([
      [0, back_wall_h, 0],
      [0, 0, curve],
      [depth + wall*2, 0, curve],
      [depth + wall*2, wrap_around, 0],
    ]), wall);

    screw_offset = back_wall_h*0.8;
    translate([2.5, screw_offset, width*0.5])
    rotate([0, 90, 0])
    drywall_countersink(d=15);

    translate([depth/2, 0, width/2])
    sphere(r=7);
  }
}

// rotate([90, 0, 0])
charge_hub();

// translate([wall, 0, 0])
// % cube([26, 48, 64]);
