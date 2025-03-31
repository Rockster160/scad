// TODO:
//   Add small space between pieces (ramps)

include <../support/vars.scad>
include <../support/scale_to.scad>
use <../support/arc.scad>
use <../support/polyround.scad>
use <../support/in_to_mm.scad>
use <../support/infill_diamonds.scad>
use <../soda_can.scad>

$fn=60;

// 2 pieces, one full piece and one side piece. Can stack full pieces together for narrow walls.

// Max spacing
fridge_shelf_angle = 1; // What is this?
fridge_w = in_to_mm(15);
fridge_d = in_to_mm(11.5);
fridge_h = in_to_mm(6.75);

foot_width = 40;

vert_margin = 30;
padding = 1;
wall = 1.5;
platform_wall = 3;
roller_angle = 2 + fridge_shelf_angle;
fit_tolerance = tolerance("near");

// in_to_mm(in) = in * 25.4;
can_w = in_to_mm(2.6);
can_h = in_to_mm(4.83); // 122.682
can_lip_h = 20;
can_cap_w = in_to_mm(2.13);
// cutout_space = fit_tolerance*4;

platform_w = fridge_w - platform_wall*2;

// can*3 = 368.046
// Fridge = 381
// Leftover space = 12.954
// | c | c | c |
// Walls can be 3, but must share walls.
side_cut_x = 168;
platform_cut_x = 130;
cut_width = 10;

can_hp = can_h + padding*2;
can_wp = can_w + padding*2;
can_pr = can_wp/2;

top_roller_length = fridge_d - platform_wall*2 - can_wp - wall*2;

presentation_angle = 60;
roller_width = can_pr + wall;
presentation_arc_w = (roller_width + wall) * sin(presentation_angle);
// a / sin(A) == b / sin(B) == c / sin(C)
// b = (c / sin(C)) * sin(B)

show_diamonds=!$preview;
show_diamonds = true;

module with_diamonds(width, height) {
  diamond_border_padding = 10;
  diamond_size = 10;

  add_infill_diamonds(diamond_border_padding, width, height, diamond_size, diamond_size, wall, preview=!show_diamonds)
  children();
}

module diamonds(width, height) {
  difference() {
    square([width-rerr2, height-rerr2]);

    translate([-rerr, -rerr, 0])
    with_diamonds(width, height)
    square([width, height]);
  }
}

module simple_can() {
  translate([0, 0, padding]) {
    // With Padding
    translate([0, 0, -padding]) cylinder(r=can_pr, h=can_hp, $fn=60);
    // Can shape
    color("green") {
      cylinder(r=can_w/2, h=can_h, $fn=60);
    }
  }
}

module slope(length, angle, wall_size) {
  translate([0, -wall_size/2, 0])
  rotate([0, 0, angle])
  square([length, wall_size]);
}

module roller_arc(inner_r, wall_size, angle) {
  translate([0, inner_r + wall, 0])
  rotate([0, 180, 90])
  arc(inner_r+wall, wall_size, angle, align="middle");
}

module bottom_roller(roller_depth, wall_size) {
  depth_between_arcs = roller_depth - presentation_arc_w - roller_width;

  translate([presentation_arc_w, 0, 0])
  roller_arc(can_pr, wall_size, presentation_angle);

  translate([presentation_arc_w, 0, 0])
  slope(depth_between_arcs, roller_angle, wall_size);

  back_arc_lift = depth_between_arcs * sin(roller_angle);

  translate([roller_depth - can_pr - wall*2, back_arc_lift, 0])
  roller_arc(can_pr, wall_size, -(90 + roller_angle/2));

  translate([roller_depth - wall - wall_size/2, back_arc_lift + can_pr, 0])
  square([wall_size, can_wp + can_lip_h]);
}

module top_roller(roller_depth, wall_size) {
  translate([0, vert_margin + can_wp, 0]) {
    slope(roller_depth - can_wp - wall*2 - platform_wall/2, -roller_angle + fridge_shelf_angle, wall_size);
  }
}

module roller_outline(roller_depth, wall_size) {
  translate([0, 10, 0]) {
    bottom_roller(roller_depth, wall_size);
    top_roller(roller_depth, wall_size);
  }
}

module side_cutout(side="inside") {
  if (side == "inside") {
    inside_width = cut_width + fit_tolerance;
    translate([side_cut_x - inside_width, vert_margin - fit_tolerance/2, 0])
      square([inside_width*2, fridge_h/2 + fit_tolerance]);
  } else {
    translate([side_cut_x - cut_width, vert_margin, 0])
      square([cut_width*2, fridge_h/2]);
  }
}

module full_side() {
  above_entry = vert_margin + can_wp + can_lip_h + wall*2;
  above_back = above_entry + can_pr;
  back_side = fridge_d - wall;
  points = [
    [0, 0, 10],
    [back_side, 0, 10],
    [back_side, above_back, 20],
    [0, above_entry, 20],
  ];
  polygon(polyRound(points));
}

module extruded_side() {
  above_entry = vert_margin + can_wp + can_lip_h + wall*2;
  above_back = above_entry + can_pr;
  back_side = fridge_d - wall;

  linear_extrude(8)
  difference() {
    intersection() {
      full_side();
      roller_outline(fridge_d - platform_wall*3, platform_wall*3);
    }
    roller_outline(fridge_d - platform_wall*3, platform_wall+fit_tolerance);
  }

  linear_extrude(wall)
  union() {
    intersection() {
      full_side();
      roller_outline(fridge_d - wall*5, wall*5);
    }
    with_diamonds(back_side, above_back)
    full_side();
  }

  linear_extrude(foot_width)
  translate([10, 0, 0])
    square([fridge_d-20, 2]);
}

module front_side() {
  difference() {
    extruded_side();
    translate([side_cut_x, -rerr, -rerr]) {
      cube([fridge_w, fridge_h, fridge_d]);
    }
  }
  linear_extrude(wall)
  intersection() {
    full_side();
    translate([side_cut_x - cut_width, 0, 0]) {
      square([cut_width, fridge_h]);
    }
  }
}

module back_side() {
  difference() {
    extruded_side();
    translate([-fridge_w + side_cut_x, -rerr, -rerr]) {
      cube([fridge_w, fridge_h, fridge_d]);
    }
    // translate([0, 0, -rerr])
    // linear_extrude(fridge_d)
    // side_cutout("inside");
  }
  linear_extrude(wall)
  intersection() {
    full_side();
    translate([side_cut_x, 0, 0]) {
      square([cut_width, fridge_h]);
    }
  }
}

module can_slot_cutout() {
  roller_cutout = 10;
  hull() {
    translate([0, can_pr + roller_cutout, 0])
    circle(can_pr);

    translate([0, can_hp - can_pr - roller_cutout, 0])
    circle(can_pr);
  }
}

module platforms() {
  difference() {
    translate([0, 0, wall])
    linear_extrude(can_hp)
    roller_outline(fridge_d - platform_wall*2, platform_wall);

    roller_cutout = 10;
    hull() {
      translate([0, can_hp - platform_wall, platform_wall + can_hp - can_wp/2 - roller_cutout])
      rotate([90, 0, 0])
      simple_can();

      translate([0, can_hp - platform_wall, platform_wall + can_wp/2 + roller_cutout])
      rotate([90, 0, 0])
      simple_can();
    }
  }
}

module plat_top() {
  plat_w = top_roller_length;
  plat_h = can_hp;

  linear_extrude(platform_wall)
  with_diamonds(plat_w, plat_h)
  difference() {
    square([plat_w, plat_h]);
    can_slot_cutout();
  }
}

module plat_front() {
  module plat() {
    difference() {
      platforms();

      translate([0, 50, -1])
      cube([300, 100, 150]);

      translate([platform_cut_x, 0, -1])
      cube([200, 100, 150]);
    }
  }
  difference() {
    plat();

    translate([0, 20, 0])
    rotate([90, 0, 0])
    linear_extrude(20)
    translate([can_pr, 0, 0])
    diamonds(platform_cut_x-can_pr, can_hp);
  }
}

module plat_back() {
  module plat() {
    difference() {
      platforms();

      translate([0, 50, -1])
      cube([250, 100, 150]);

      translate([0, -50, -1])
      cube([platform_cut_x, 100, 150]);
    }
  }
  difference() {
    plat();

    translate([120, 0, 0])
    rotate([90, 0, 45])
    linear_extrude(100)
    diamonds(220, can_hp);
  }
}

module demoplat() {
  plat_w = top_roller_length;
  plat_h = can_hp;

  linear_extrude(platform_wall)
  square([plat_w, 10]);
}
// demoplat();


// front_side();
back_side();
// plat_top();
// plat_front();
// plat_back();



// above_entry = vert_margin + can_wp + can_lip_h + wall*2;
// above_back = above_entry + can_pr;
// back_side = fridge_d - wall;
// // b, w, h, dw, dh, s

// add_infill_diamonds(10, back_side, above_back, 10, 10, wall, preview=$preview)
// full_side();
// can();
// infill_diamonds(3, 3, 10, 10, 1);
