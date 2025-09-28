// Outlet Protector Deflector for under-sink outlet
// Prevents faucet extender weight from knocking plug out

module deflector(
  width=50,       // total width of plate in mm
  depth=10,       // how far deflector lip projects out
  height=20,      // plate height covering outlet edge
  thickness=4,    // plate thickness
  screw_d=3.2,    // screw shank diameter (~#6 screw)
  cs_d=8,         // countersink diameter
  cs_angle=82     // countersink cone angle in degrees
) {
  // base plate
  difference() {
    cube([width, thickness, height], center=true);
    // through screw hole
    translate([0, thickness/2+0.1, 0])
      cylinder(h=thickness+0.2, d=screw_d, center=true);
    // countersink cone
    translate([0, thickness/2+0.1, 0])
      rotate([180,0,0])
        cylinder(h=thickness+1, d1=cs_d, d2=screw_d, center=true);
  }
  // deflector lip
  translate([0, thickness/2, height/2 - depth/2])
    cube([width - 10, thickness, depth], center=true);
}

// render
deflector();
