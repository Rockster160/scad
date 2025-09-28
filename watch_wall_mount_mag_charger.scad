include <support/vars.scad>
include <support/polyround.scad>
include <support/linepath.scad>
include <support/countersink.scad>

$fn = $preview ? 30 : 100;

charger_dia = 27.71 + tolerance("near");
// charger_d = 7.5;
charger_d = 6.2 + tolerance("loose");
conn_wire_leng = 10;
conn_wire_dia = 3.7 + tolerance("friction");
wire_dia = 2.65 + tolerance("friction");

back_wall = wall_size("paper");

module push_slot() {
  cylinder(r=charger_dia/2, h=charger_d, center=true);
}

module wire_slot() {
  rotate([0, 0, 40])
  translate([charger_dia/2 - 1, 0, 0]) {
    translate([0, -conn_wire_dia/2, 0])
    cube([conn_wire_leng+2, conn_wire_dia, charger_d]);

    translate([0, -wire_dia/2, 0])
    cube([30, wire_dia, charger_d]);

    rotate([0, 90, 0])
    cylinder(r=wire_dia/2, h=30);
  }
  cylinder(r=charger_dia/4, h=20, center=true);
}

module mounted_bracket(width, height, display_angle) {
  wall_length = height * 0.7;
  difference() {
    linear_extrude(width)
    path(polyRound([
      [0, 0, 0],
      [0, height, 0],
      [wall_length * cos(display_angle), height - (wall_length * sin(display_angle)), 0],
    ]), charger_d/2 + back_wall); //

    translate([-back_wall-rerr, height/2, width/2]) {
      rotate([0, -90, 0]) {
        push_slot();
        wire_slot();
      }
    }

    screw_offset = wall_length*0.8;
    translate([screw_offset * cos(display_angle), height - (screw_offset * sin(display_angle)), width/2])
    rotate([90, 0, -display_angle - (display_angle/2)])
    drywall_countersink(d=15);
  }
}


// mirror([0, 0, 1])

// Watch
mounted_bracket(50, 50, 20);

// AirPods
// mounted_bracket(60, 50, 30);
