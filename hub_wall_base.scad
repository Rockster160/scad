include <support/vars.scad>
include <support/polyround.scad>
include <support/linepath.scad>
include <support/countersink.scad>

$fn = $preview ? 30 : 100;

wall = wall_size("thin");

depth = 34 + tolerance("loose");
size = 88;
back_wall_h = size-20;
wrap_around = size/4;
width = size-1;

module charge_hub() {
  difference() {
    linear_extrude(width)
    path(polyRound([
      [0, back_wall_h, 0],
      [0, 0, 4],
      [depth + wall*2, 0, 4],
      [depth + wall*2, wrap_around, 0],
    ]), wall);

    screw_offset = back_wall_h*0.8;
    translate([2.5, screw_offset, width*0.5])
    rotate([0, 90, 0])
    drywall_countersink(d=15);
  }
}

// rotate([90, 0, 0])
charge_hub();

// % cube(88);
