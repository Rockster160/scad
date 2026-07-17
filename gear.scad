// Parametric stylized spur gear
// Measure the physical part and update the values below.

// ---- MEASUREMENTS (mm) ----
tooth_count      = 9;    // number of teeth (count lobes)
outer_diameter   = 37;   // tip-to-tip across opposite teeth
root_diameter    = 19.85;   // diameter of the body between teeth (valley to valley)
tooth_tip_width  = 4.65;    // width of the rounded tip of a tooth
gear_thickness   = 4.25;    // overall plate thickness
fillet_radius    = 1.2;    // radius of the concave fillet where teeth meet the body

hub_diameter     = 13.4;    // raised central hub outer diameter
total_height     = 10.87;   // from base of gear plate to top of hub
hub_height       = total_height - gear_thickness;  // extra height of hub above the plate

// The hub top is hollow: a circular recess, and inside that a deeper square recess.
hub_inner_diameter  = 10.7;   // measured diameter of the mating spoke this hollow slips over
hub_inner_clearance = 0.5;    // added to hub_inner_diameter for fit over the mating spoke
hub_inner_depth     = 4.12;   // depth of the circular hollow from top of hub (ring floor)

square_size        = 6.75;   // nominal side length of the square recess (measured off the part)
square_clearance   = 0.6;    // extra added to the side length for fit (total side = square_size + square_clearance)
square_corner_r    = 0.4;    // corner radius on the square recess
square_depth       = 6.72;   // depth of the square recess from top of hub (must be > hub_inner_depth)

// The circular hollow has a flat on one side (D-shape) to grip a keyed metal shaft.
// The flat is coplanar with one face of the (clearance'd) square recess by default.
hub_inner_flat_distance = (square_size + square_clearance) / 2;

bore_diameter      = 4.85;   // center bore, goes all the way through

$fn = 128;

module gear(
  n         = tooth_count,
  od        = outer_diameter,
  rd        = root_diameter,
  tip_w     = tooth_tip_width,
  th        = gear_thickness,
  fr        = fillet_radius,
  hub_d     = hub_diameter,
  hub_h     = hub_height,
  inner_d   = hub_inner_diameter,
  inner_c   = hub_inner_clearance,
  inner_dp  = hub_inner_depth,
  flat_d    = hub_inner_flat_distance,
  sq        = square_size,
  sq_c      = square_clearance,
  sq_cr     = square_corner_r,
  sq_d      = square_depth,
  bore_d    = bore_diameter
) {
  outer_r = od / 2;
  root_r  = rd / 2;
  tip_r   = tip_w / 2;
  tip_center_r = outer_r - tip_r;
  total_h = th + hub_h;

  difference() {
    union() {
      linear_extrude(height = th)
        gear_2d(n, outer_r, root_r, tip_r, tip_center_r, fr);
      // raised hub
      cylinder(h = total_h, d = hub_d);
    }
    // shallow circular hollow in top of hub — a D-shape: full circle minus a chord on +Y.
    // The flat side sits at y = flat_d, coplanar with the +Y face of the square recess.
    let (d = inner_d + inner_c)
      translate([0, 0, total_h - inner_dp])
        intersection() {
          cylinder(h = inner_dp + 0.01, d = d);
          translate([-d, -d, -0.01])
            cube([2 * d, d + flat_d, inner_dp + 0.03]);
        }
    // deeper square recess inside the circular hollow (with clearance for fit, rounded corners)
    translate([0, 0, total_h - sq_d])
      linear_extrude(height = sq_d + 0.01)
        offset(r = sq_cr)
          square(sq + sq_c - 2 * sq_cr, center = true);
    // center bore, all the way through
    translate([0, 0, -1])
      cylinder(h = total_h + 2, d = bore_d);
  }
}

module gear_2d(n, outer_r, root_r, tip_r, tip_center_r, fr) {
  // grow-then-shrink offset fills concave inner corners with radius fr,
  // producing fillets where each tooth blends into the body.
  offset(r = -fr) offset(r = fr)
    union() {
      circle(r = root_r);
      for (i = [0 : n - 1]) {
        rotate([0, 0, i * 360 / n])
          tooth(root_r, tip_r, tip_center_r);
      }
    }
}

module tooth(root_r, tip_r, tip_center_r) {
  hull() {
    translate([root_r * 0.6, 0]) circle(r = tip_r);
    translate([tip_center_r, 0])  circle(r = tip_r);
  }
}

gear();
