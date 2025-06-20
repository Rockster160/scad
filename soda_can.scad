include <support/in_to_mm.scad>

module quick_can(w, h) {
  cylinder(r=w/2, h=h);
}

module full_can(w, h, upper_lip_h, lower_lip_h, cap_w) {
  // Bottom Lip
  cylinder(lower_lip_h, cap_w/2, w/2);

  // Inner
  translate([0, 0, lower_lip_h])
  cylinder(h-upper_lip_h-lower_lip_h, w/2, w/2);

  // Upper Lip
  translate([0, 0, h-upper_lip_h])
  cylinder(upper_lip_h, w/2, cap_w/2);
}

module celsius() {
  color("white") {
    celsius_can_w = 57.6;
    celsius_can_h = 155;
    celsius_can_lip_h = 8;
    celsius_can_cap_w = 53.95;

    full_can(celsius_can_w, celsius_can_h, celsius_can_lip_h, celsius_can_lip_h, celsius_can_cap_w);
  }
}

module can() {
  soda_can_w = in_to_mm(2.6);      // 66.04
  soda_can_h = in_to_mm(4.83);     // 122.682
  soda_can_lip_h = 20;             // 508
  soda_can_cap_w = in_to_mm(2.13); // 54.0525

  color("green") {
    full_can(soda_can_w, soda_can_h, soda_can_lip_h, soda_can_lip_h, soda_can_cap_w);
    // // Bottom Lip
    // cylinder(3, 48/2, 53/2);

    // // Base slide
    // translate([0, 0, 3])
    // cylinder(6, 53/2, can_w/2);

    // // Side
    // translate([0, 0, 9])
    // cylinder(96, can_w/2, can_w/2);

    // // Top Slide
    // translate([0, 0, 105])
    // cylinder(16, can_w/2, 52.5/2);

    // // Top Lip
    // translate([0, 0, 121])
    // cylinder(2, 53.5/2, 53.5/2);
  }
}

// quick_can();
// can();
// celsius();
