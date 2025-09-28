include <support/vars.scad>;
include <support/scale_to.scad>;
include <support/in_to_mm.scad>;
include <qr.scad>;

desired_height = 25.4;
// ratio = 0.15875

// -------------------------------------------------------------------------------------------------

// Try to keep everything in multiples of 0.4
page_height = in_to_mm(1);
overhang = 1.6;
cover_height = page_height + overhang;
page_width = 18;
pages_thickness = 4.8;
cover_thickness = 0.8;
open_angle = 35;
font_size = page_height / 7.5;
text_depth = 0.3;
qr_width = page_width - 2.4;
// page_height = 160;
// overhang = 2;
// cover_height = page_height + overhang;
// page_width = 110;
// pages_thickness = 14;
// cover_thickness = 1.8;
// open_angle = 35;
// font_size = 20;
// text_depth = 1.5;

full_height = cover_height;
full_width = page_width + overhang;
full_depth = pages_thickness + cover_thickness;
font="IM FELL English SC";
// $fn = 10;
$fn = 64;

// -------------------------------------------------------------------------------------------------

full_book();

module full_book() {
  scale_to(page_height, desired_height, [1, 1, 1]) {
    open_book();
    // color("black")
    outer_book();
  }
}

function spacing(lines, i) = full_height - (font_size * 1.2) * (i + 1);

module svg(filename) {
  import(str("/Users/rocco/code/scad/assets/qr/", filename, ".svg"), dpi=25.4);
}

module open_book() {
  book_half("left");
  book_half("right");
  spine();
}

module book_half(side) {
  angle = open_angle / 2;

  mirror([0, side == "left" ? 0 : 1, 0])
  rotate([0, 0, angle]) {
    translate([0, pages_thickness, 0])
      cube([full_width, cover_thickness, cover_height]);
    cube([page_width, pages_thickness, page_height]);
  }
}

module spine() {
  angle = 180 - open_angle + rerr;
  rot = 180 - (angle/2);

  h_fill = page_height + rerr;
  h_cov = cover_height + rerr;
  w_fill = pages_thickness - rerr;

  // Filler up to page height (Z = page_height)
  rotate([0, 0, rot])
    rotate_extrude(angle, convexity=10)
      translate([rerr, 0])
        square([w_fill, h_fill]);

  // Curved spine cover (Z = cover height)
  difference() {
    rotate([0, 0, rot])
    rotate_extrude(angle+40, -20)
      translate([pages_thickness, 0])
        square([cover_thickness+0.2, h_cov]);

        rotate([0, 0, rot])
        translate([pages_thickness-1, -page_width, page_height+rerr])
        cube([1, page_width, overhang+rerr2]);

        mirror([0, 1, 0])
        rotate([0, 0, rot])
        translate([pages_thickness-1, -page_width, page_height+rerr])
        cube([1, page_width, overhang+rerr2]);
  }
}

module cover_text(lines) {
  rotate([0, 0, -open_angle/2]) // align with right cover
  for (i = [0:len(lines)-1]) {
    translate([0.4 + full_width/2, -(pages_thickness + cover_thickness) - rerr, spacing(lines, i)])
      rotate([90, 0, 0])
        linear_extrude(text_depth)
          offset(rerr)
          text(lines[i], size=font_size, font=font, halign="center", valign="center");
  }
}

module add_qr() {
  svg_width = 21;
  scale_factor = qr_width / svg_width;

  rotate([0, 0, open_angle/2])
  translate([
    full_width/2 + qr_width/2 + 0.8,
    (pages_thickness + cover_thickness) + text_depth - rerr,
    full_height/2 - qr_width/2
  ])
  mirror([1, 0, 0])
    rotate([90, 0, 0])
      linear_extrude(text_depth)
        scale([scale_factor, scale_factor, 1])
        svg("lll");
}

module outer_book() {
  cover_text([
    "Led",
    "By",
    "Love",
    "Library",
  ]);
  add_qr();
}
