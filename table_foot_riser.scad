include <support/vars.scad>
include <support/in_to_mm.scad>

// How much higher the table needs to sit
lift = 40;

// The leveler foot stays threaded in the frame and drops into a pocket on top,
// so the load is pure compression and nothing printed has to hold a thread.
foot_d = in_to_mm(1);
pocket_d = foot_d + tol*2;
pocket_depth = 5;

shell = wall_size("strong");
top_d = pocket_d + shell*2;
// Wider base keeps the riser from tipping when the table gets nudged
base_d = top_d + 8;
height = lift + pocket_depth;
chamfer = 1;

$fn = 120;
// Clearance between risers on the build plate
spacing = base_d + 5;

for (x = [0, 1], y = [0, 1]) {
  translate([x*spacing, y*spacing, 0])
  riser();
}

module riser() {
  difference() {
    hull() {
      translate([0, 0, chamfer])
      cylinder(d=base_d, h=rerr);

      cylinder(d=base_d - chamfer*2, h=rerr);

      translate([0, 0, height - chamfer])
      cylinder(d=top_d, h=rerr);

      translate([0, 0, height - rerr])
      cylinder(d=top_d - chamfer*2, h=rerr);
    }

    translate([0, 0, lift])
    cylinder(d=pocket_d, h=pocket_depth + rerr);

    // Lead-in so the foot finds the pocket without lining it up by eye
    translate([0, 0, height - chamfer])
    cylinder(d1=pocket_d, d2=pocket_d + chamfer*2, h=chamfer + rerr);
  }
}
