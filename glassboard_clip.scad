include <support/vars.scad>
include <support/roundededge.scad>
include <support/polyround.scad>
include <support/countersink.scad>
include <support/in_to_mm.scad>

module glassboard_clip(w, d, h, wall) {
  difference() {
    cube([w, d, h + wall]);

    translate([w/2, w/2, -rerr])
    rotate([180, 0, 0])
    gold_countersink();

    translate([-rerr, w, wall])
    cube([w+1, d+1, h+1]);

    translate([0, 0, h + wall])
    rotate([0, 90, 0])
    chamfer(3, w);

    translate([0, w, h + wall])
    mirror([1, 0, 0])
    rotate([180, 90, 0])
    chamfer(3, w);

    mirror([1, 0, 0])
    rotate([0, 270, 0])
    chamfer(3, w);

    translate([0, d, 0])
    rotate([180, 270, 0])
    chamfer(3, w);

    translate([0, d, wall])
    mirror([1, 0, 0])
    rotate([180, 90, 0])
    chamfer(3, w);
  }
  translate([0, w, wall])
  mirror([1, 0, 0])
  rotate([0, -90, 0])
  fillet(2, w);
}

module clip(clip_width, depth, bezel, wall) {
  clip_base = 5;

  difference() {
    points = [
      [0, 0, 2],
      [0, depth + wall, 0],
      [clip_base, depth + wall, 0],
      [clip_base, wall, 2],
      [clip_base + bezel, wall, 2],
      [clip_base + bezel, 0, 2],
    ];

    translate([0, clip_width/2, 0])
    rotate([90, 0, 0])
    linear_extrude(clip_width)
    polygon(polyRound(points));

    translate([2, 0, 0])
    rotate([0, -10, 0])
    translate([clip_base/2, 0, -rerr])
    nail_countersink(4, 0.4); // Pin/Small nail sized
  }
}

// Glassboard
// glassboard_clip(w=15, d=35, h=in_to_mm(1/4 + 1/16), wall=wall_size("solid"));

// Android Tablet
// depth=10.5, bezel=15
clip(clip_width=10, depth=12, bezel=13, wall=wall_size("flimsy"));

// translate([0, 0, wall_size("thin")])
// # cube([10.5, 10.5, 10.5]);
