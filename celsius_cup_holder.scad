include <support/vars.scad>

$fn = $preview ? 30 : 100;

module cupholder(top_dia, bottom_dia, depth, can_width, can_tol) {
  difference() {
    cylinder(depth, bottom_dia/2 - tolerance("loose"), top_dia/2 - tolerance("loose"), center=false);
    translate([0, 0, -rerr])
    cylinder(r=can_width/2 + can_tol/2, h=depth+rerr2, center=false);
  }
}

celsius_can = 57.7;
v8_can = 53;

tesla_top_dia = 82;
tesla_bottom_dia = 77;
tesla_depth = 69;
tesla = [tesla_top_dia, tesla_bottom_dia, tesla_depth];

chelsea_top_dia = 95; // + 15
chelsea_bottom_dia = 72; // + 7
chelsea_depth = 80; // 110 for tall one
chelsea = [chelsea_top_dia, chelsea_bottom_dia, chelsea_depth];

can_tol = 1;

// Celsius Tesla
// cupholder(tesla[0], tesla[1], tesla[2], celsius_can, can_tol);

// V8 Tesla
// cupholder(tesla[0], tesla[1], tesla[2], v8_can, can_tol);

// Celsius Chelsea
cupholder(chelsea[0], chelsea[1], chelsea[2], celsius_can, can_tol);

// V8 Chelsea
// cupholder(chelsea[0], chelsea[1], chelsea[2], v8_can, can_tol);
