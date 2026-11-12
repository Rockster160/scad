include <support/scale_to.scad>
include <support/in_to_mm.scad>
include <support/vars.scad>

desired_width = in_to_mm(2.5);
height = in_to_mm(0.65);
wall = wall_size("paper") * 2; // wall_size("thin");
base_thickness = 1.2; // vase mode: wall is one pass, so the floor needs its own thickness
corner_radius = 8;
top_width = desired_width + 13;

function ratio(a, b) = b / a;
// 127/140

starting_width = in_to_mm(3); // Do not change
scale_to(starting_width, desired_width, [1, 1, 1]) tray(
  base_x = starting_width, // body X at base
  base_y = starting_width, // body Y at base
  wall_h = height,         // wall height
  base_t = base_thickness, // floor thickness
  wall_t = wall,     // wall thickness
  body_fillet = corner_radius, // body corner radius
  sp_width = 25,       // spout width at base (unrotated)
  sp_depth = 40,       // spout depth at base (longer to match reference)
  sp_fillet = corner_radius, // spout corner radius (set 0 for sharp)
  rect_scale = ratio(desired_width, top_width),   // body top/base scale
  sp_inset = 12,        // pulls spout toward body along the 45° diagonal
  $fn = 64
);

module tray(base_x, base_y, wall_h, base_t, wall_t,
            body_fillet, sp_width, sp_depth, sp_fillet,
            rect_scale, sp_inset) {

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
  // Spout footprint at an explicit anchor position and size. Rotated 45°
  // so the spout points diagonally out from the body corner.
  module spout_slice_2d(anchor_pos, sw, sd, fr, inset) {
    pre_w = max(0.01, sw - 2*fr);
    pre_h = max(0.01, sd - 2*fr);
    ux = 1/sqrt(2);
    uy = -1/sqrt(2);
    translate([anchor_pos - inset*ux, -anchor_pos - inset*uy]) rotate(45)
      offset(r = fr) square([pre_w, pre_h], center = true);
  }

  // Geometry constants.
  h_full = wall_h + base_t;

  // Body corner anchor: center of the fillet arc at the +X/-Y corner. The
  // spout attaches here. Scales with the body extrude at the top.
  sp_pos_base = base_x/2 - body_fillet;
  sp_pos_top  = sp_pos_base * rect_scale;

  // Spout size at the top: grow width and depth by the SAME absolute amount
  // that the body walls move outward over h_full. That gives the spout's
  // NE/SW side walls the same slope as the body walls — so a stacked tray
  // seats with full-surface contact on both the body walls AND the spout
  // side walls at the same nesting depth, instead of catching at the join.
  outer_growth = base_x * (rect_scale - 1);
  sp_width_top = sp_width + outer_growth;
  sp_depth_top = sp_depth + outer_growth;

  // Inner-cavity scale so body's inner walls run parallel to outer walls.
  // Outer extrude spans h_full; inner extrude spans wall_h. Match slopes.
  outer_body_slope = base_x * (rect_scale - 1) / h_full;
  inner_body_base  = base_x - 2*wall_t;
  inner_rect_scale = (inner_body_base + outer_body_slope * wall_h) / inner_body_base;

  // Outer spout: hull between the base slice at body corner (unscaled) and
  // the top slice at body corner (scaled position, absolute-growth size).
  module outer_spout_3d() {
    hull() {
      linear_extrude(0.01)
        spout_slice_2d(sp_pos_base, sp_width, sp_depth, sp_fillet, sp_inset);
      translate([0, 0, h_full - 0.01]) linear_extrude(0.01)
        spout_slice_2d(sp_pos_top, sp_width_top, sp_depth_top, sp_fillet, sp_inset);
    }
  }

  // Inner spout cavity: same construction, both slices offset(-wall_t)
  // inward. Top slice sits just above the outer shell's top so the spout
  // is open (no cap), mirroring how the body cavity extends past h_full.
  module inner_spout_3d() {
    translate([0, 0, base_t + 0.1]) hull() {
      linear_extrude(0.01)
        offset(delta = -wall_t)
          spout_slice_2d(sp_pos_base, sp_width, sp_depth, sp_fillet, sp_inset);
      translate([0, 0, h_full - base_t]) linear_extrude(0.01)
        offset(delta = -wall_t)
          spout_slice_2d(sp_pos_top, sp_width_top, sp_depth_top, sp_fillet, sp_inset);
    }
  }

  // Outer shell
  module outer_shell() {
    union() {
      linear_extrude(height = h_full, scale = rect_scale)
        body_outer_2d(base_x, base_y, body_fillet);
      outer_spout_3d();
      // flat base
      linear_extrude(height = base_t)
        union() {
          body_outer_2d(base_x, base_y, body_fillet);
          spout_slice_2d(sp_pos_base, sp_width, sp_depth, sp_fillet, sp_inset);
        }
    }
  }

  // Inner cavity
  module inner_cavity() {
    union() {
      translate([0, 0, base_t + 0.1])
        linear_extrude(height = wall_h, scale = inner_rect_scale)
          body_inner_2d(base_x, base_y, body_fillet, wall_t);
      inner_spout_3d();
    }
  }

  difference() {
    outer_shell();
    inner_cavity();
  }
}
