include <support/scale_to.scad>
include <support/in_to_mm.scad>
include <support/vars.scad>

desired_width = in_to_mm(3);
height = in_to_mm(0.75);
wall = wall_size("paper") * 2; // wall_size("thin");
corner_radius = 8;
top_width = desired_width + 13;

function ratio(a, b) = b / a;
// 127/140

starting_width = in_to_mm(3); // Do not change
scale_to(starting_width, desired_width, [1, 1, 1]) tray(
  base_x = starting_width, // body X at base
  base_y = starting_width, // body Y at base
  wall_h = height,         // wall height
  base_t = wall,     // floor thickness
  wall_t = wall,     // wall thickness
  body_fillet = corner_radius, // body corner radius
  sp_width = 30,       // spout width at base (unrotated)
  sp_depth = 32,      // spout height at base (unrotated)
  sp_fillet = corner_radius, // spout corner radius (set 0 for sharp)
  rect_scale = ratio(desired_width, top_width),   // body top/base scale
  sp_scale = ratio(desired_width, top_width),     // spout top/base scale
  sp_inset = 8,        // pulls spout toward body along the 45° diagonal
  $fn = 64
);

module tray(base_x, base_y, wall_h, base_t, wall_t,
            body_fillet, sp_width, sp_depth, sp_fillet,
            rect_scale, sp_scale, sp_inset) {

  // Body (rounded rectangle)
  module body_outer_2d(w, d, r) {
    offset(r = r) square([w - 2*r, d - 2*r], center = true);
  }
  module body_inner_2d(w, d, r, t) { offset(delta = -t) body_outer_2d(w, d, r); }

  // Spout placement helper: enter at BR corner, pull inward by sp_inset
  // module spout_anchor(w, d, r, sw, sd, inset) {
  //   wx = w/2 - r;
  //   dy = d/2 - r;
  //   hx = sw/2;
  //   hy = sd/2;
  //   cos45 = 1/sqrt(2);
  //   sin45 = cos45;

  //   // rotated bottom-right corner of the rectangle
  //   cx = hx*cos45 + hy*sin45;
  //   cy = hx*sin45 - hy*cos45;

  //   // pull inward along 45° diagonal
  //   u = inset / sqrt(2);

  //   translate([wx + cx - u, -dy + cy + u]) rotate(45) children();
  // }
  module spout_anchor(w, d, r, sw, sd, inset) {
  wx = w/2 - r;
  dy = d/2 - r;

  // vector along 45° (normalized)
  ux = 1/sqrt(2);
  uy = -1/sqrt(2);

  // place the *center* of the spout along that ray
  translate([wx - inset*ux, -dy - inset*uy]) rotate(45)
    children();
}

  // Spout (rounded square at 45°)
  module spout_outer_2d(w, d, r, sw, sd, fr, inset) {
    // shrink pre-offset so outside size stays near s when fr>0
    pre_w = max(0.01, sw - 2*fr);
    pre_h = max(0.01, sd - 2*fr);
  spout_anchor(w, d, r, sw, sd, inset)
      offset(r = fr) square([pre_w, pre_h], center = true);
  }
  module spout_inner_2d(w, d, r, sw, sd, fr, inset, t) {
    offset(delta = -t) spout_outer_2d(w, d, r, sw, sd, fr, inset);
  }

  // Outer shell
  module outer_shell() {
    union() {
      linear_extrude(height = wall_h + base_t, scale = rect_scale)
        body_outer_2d(base_x, base_y, body_fillet);
      linear_extrude(height = wall_h + base_t, scale = sp_scale)
        spout_outer_2d(base_x, base_y, body_fillet, sp_width, sp_depth, sp_fillet, sp_inset);
      // flat base
      linear_extrude(height = base_t)
        union() {
          body_outer_2d(base_x, base_y, body_fillet);
          spout_outer_2d(base_x, base_y, body_fillet, sp_width, sp_depth, sp_fillet, sp_inset);
        }
    }
  }

  // Inner cavity
  module inner_cavity() {
    translate([0, 0, base_t+0.1]) union() {
      linear_extrude(height = wall_h, scale = rect_scale)
        body_inner_2d(base_x, base_y, body_fillet, wall_t);
      linear_extrude(height = wall_h, scale = sp_scale)
        spout_inner_2d(base_x, base_y, body_fillet, sp_width, sp_depth, sp_fillet, sp_inset, wall_t);
    }
  }

  difference() {
    outer_shell();
    inner_cavity();
  }
}
