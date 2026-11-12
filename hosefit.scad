include <support/vars.scad>
include <support/threads.scad>
include <support/polyround.scad>

$fn = 100;

tol = tolerance("friction");
wall = wall_size("strong");

// Measured on the fast profile: 37.8 modelled -> 37.09 printed (4mm wall),
// 37.1 modelled -> 36.5 printed (3mm wall). Holes land this much under, so add
// it back when a bore has to hit a real size.
bore_shrink = 0.6;

function in_to_mm(in) = in * 25.4;
function inner_to_outer(id) = id - wall*2 - tol*4;

// Desired *printed* bore -> the size outer_connector needs, undoing its tol and
// the printer's shrink.
function bore_to_size(bore) = bore + bore_shrink - tol*2;

converter_angle = 30; // Max angle, generally matches the angle your print can tower at without support.

skill_saw = 35.3;
table_saw = 64;
miter_saw = 64.2;
sander = 63.7;
yellow_vac = 40.7;
shop_vac_outer_d = 57.75; // OD
shop_vac = inner_to_outer(shop_vac_outer_d);

// Port steps 35.75 -> 37.
vac_port = 35.75;
vac_port_lock = 37;
vac_port_bore = 35.2; // Target printed ID. One diameter the whole way.

universal_adapter_f = 65;
universal_adapter_m = universal_adapter_f - wall*2 - tol*2;

hose = in_to_mm(2.5);
h = in_to_mm(1);

// Miter needs a lift from bottom 1/3?

// hose_thread_majord = 73;
// hose_thread_minord = 60;
hose_thread_majord = 70;
hose_thread_minord = 63;
hose_thread_pitch = 10;
hose_adaptor_h = h*1.5;
// HOSE
// {
//   69.8 // Thread OD
//   60 // Plastic OD
//   6 // Thread spacing (Pitch)
//   7 // Thread width
//   ~ 3.5 // Threads per inch
// }

module outer_connector(size, height=h, w=wall) {
  difference() {
    cylinder(r=size/2 + tol + w, h=height);

    translate([0, 0, -rerr])
    cylinder(r=size/2 + tol, h=height + rerr*2);
  }
}

// w1/w2 let the wall taper along with the bore, so a part can start strong and end thin.
module adapter_tube(d1, d2, height=h, w1=wall, w2=wall) {
  difference() {
    cylinder(height, d1/2 + tol + w1, d2/2 + tol + w2);

    translate([0, 0, -rerr])
    cylinder(height + rerr*2, d1/2 + tol, d2/2 + tol);
  }
}

module threaded_hose_adapter() {
  difference() {
    cylinder(r=hose_thread_majord/2 + wall + tol, h=hose_adaptor_h);

    translate([0, 0, -rerr])
    mirror([1, 1, 0])
    metric_thread(hose_thread_majord, hose_thread_pitch, hose_adaptor_h + rerr*2, internal=true);
  }
}

module adapter(od1, od2, offset_h=h, include_base=true) {
  s1 = od1 > od2 ? od1 : od2;
  s2 = od1 > od2 ? od2 : od1;

  if (include_base) {
    outer_connector(s1);
  }

  angled_height = (s1 - s2) * cos(converter_angle);
  translate([0, 0, offset_h - rerr])
  adapter_tube(s1, s2, angled_height);

  translate([0, 0, offset_h + angled_height - rerr*2])
  outer_connector(s2);
}

module hose_to_vac() {
  threaded_hose_adapter();

  adapter(hose_thread_majord, shop_vac, offset_h=hose_adaptor_h, include_base=false);
}

module hose_to_adapter() {
  threaded_hose_adapter();

  adapter(hose_thread_majord, universal_adapter_f, offset_h=hose_adaptor_h, include_base=false);
}

module uni_to_size(size) {
  adapter(universal_adapter_m, size);
}

// outer_connector(skill_saw, height=5);
// outer_connector(table_saw, height=5);
// outer_connector(sander, height=5);
// outer_connector(40);

module oval(o=0) {
  nw = 40/2;
  nh = 20/2;

  polygon(polyRound([
    [-nw + o,      -nh + o, 10],
    [nw - o,       -nh + o, 10],
    [nw + nh - o,  0,       10],
    [nw - o,       nh - o,  10],
    [-nw + o,      nh - o,  10],
    [-nh - nw + o, 0,       10],
  ]));
}

module nozzle_tube() {
  difference() {
    oval();

    oval(wall);
  }
}

module nozzle(tube_height) {
  difference() {
    uni_to_size(0);

    linear_extrude(150)
    oval();
  }

  difference() {
    translate([0, 0, h + rerr])
    linear_extrude(tube_height)
    nozzle_tube();

    angled_height = universal_adapter_m * cos(converter_angle);
    translate([0, 0, h])
    cylinder(angled_height + rerr*2, universal_adapter_m/2 + tol, tol);
  }

  bend_h = 45;
  nw = 40; // (Taken from above)
  nh = 20; // (Taken from above)
  angle_fix_y = 1.3;
  angle_fix_z = 5;

  difference() {
    translate([0, angle_fix_y, tube_height + h - angle_fix_z])
    rotate([15, 0, 0])
    linear_extrude(bend_h)
    nozzle_tube();

    translate([0, 0, tube_height + h - bend_h])
    linear_extrude(bend_h)
    oval(wall);

    // Hard coding offsets to save time
    w = nw + wall*4;
    # translate([-w/2, -68, tube_height + h + 10])
    rotate([-20, 0, 0])
    cube([w, w, w]);
  }
}

// Height of a taper between two diameters at a given angle (measured off vertical).
function taper_height(d1, d2, angle=converter_angle) = (max([d1, d2]) - min([d1, d2]))/2 / tan(angle);

// Round funnel that necks down to a narrow point.
//   tip_d:     bore at the point
//   tip_h:     straight section at the point, for reach into corners
//   base_d:    what the socket slides onto
//   base_h:     straight socket length before the taper starts
//   base_wall:  wall over the socket. Thinner lets it flex onto the locking step
//               instead of stopping dead against it.
//   tip_wall:   wall over the straight section; the taper thins into it
//   tip_angle:  bevel cut at the very end, off horizontal
//   taper_angle: off vertical. Shallower prints cleaner; 45 is about the limit
//                before the inside of the taper needs support.
module pointer(tip_d=8, tip_h=60, base_d=universal_adapter_m, base_h=in_to_mm(1.5),
               base_wall=wall_size("weak"), tip_wall=wall_size("flimsy"),
               tip_angle=30, taper_angle=converter_angle) {
  taper_h = taper_height(base_d, tip_d, taper_angle);
  tip_z = base_h + taper_h - rerr*2;
  tip_r = tip_d/2 + tol + tip_wall;

  outer_connector(base_d, base_h, base_wall);

  translate([0, 0, base_h - rerr])
  adapter_tube(base_d, tip_d, taper_h, w1=base_wall, w2=tip_wall);


  difference() {
    translate([0, 0, tip_z])
    outer_connector(tip_d, tip_h, tip_wall);

    translate([-tip_r, -tip_r*2, tip_z + tip_h])
    rotate([0, tip_angle, 0])
    cube(tip_r*4);
  }
}

// Short coupon of just the socket, for checking fit without printing the whole part.
module fit_test(size, height=10, w=wall_size("weak")) {
  outer_connector(size, height, w);
}

// fit_test(bore_to_size(vac_port_bore));

pointer(base_d=bore_to_size(vac_port_bore));

// nozzle(150);


// uni_to_size(skill_saw);
// uni_to_size(miter_saw);
// uni_to_size(table_saw);
// difference() {
//   uni_to_size(sander);
//   cube([3, 80, 5], center=true);
// }

// hose_to_vac(); // Complete
// hose_to_adapter(); // Complete
