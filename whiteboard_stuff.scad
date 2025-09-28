include <support/vars.scad>
include <support/roundedcube.scad>
include <support/countersink.scad>

eraser_padding = 5;
eraser = [
  30 + eraser_padding,
  52 + eraser_padding,
  125
];
marker = [19, 19, 121];
marker_count = 13;
markers_deep = 3;

marker_slot = [
  ceil(marker_count / markers_deep) * marker.x, // 95
  marker.y * markers_deep, // 57
  marker.z
];

wall = wall_size("thin");

holder_h = 50;
holder_d = wall + marker_slot.y + wall;
holder_w = wall + eraser.x + wall + marker_slot.x + wall;
holder = [
  holder_w,
  holder_d,
  holder_h
];

inner_d = holder_d - wall*2;

doround = true;

module screw() {
  rotate([90, 0, 0])
  translate([wall + eraser.x/2, holder_h-10, -wall - eraser.y - wall - 1])
  drywall_countersink(d=holder_d);
}

difference() {
  roundedcube(holder, radius=5, doround=doround);

  translate([wall, (holder_d - eraser.y)/2, wall])
  roundedcube(eraser, radius=5, doround=doround);

  translate([wall + eraser.x + wall, wall, wall])
  roundedcube(marker_slot, radius=5, doround=doround);

  screw();

  translate([holder_w, 0, 0])
  mirror([holder_w/2, 0, 0])
  screw();
}
