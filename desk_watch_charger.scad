include <support/vars.scad>
include <support/polyround.scad>

$fn = $preview ? 30 : 100;

// Modeled standing on the desk: x runs back from the desk's front edge, y is up from the
// desk's top, z runs along the edge.

desk = 16;
desk_gap = desk + tolerance("tight");
jaw = wall_size("weak");
lip = wall_size("strong");
plate = wall_size("weak");

charger_dia = 27.71 + tolerance("tight");
charger_d = 6.2 + tolerance("loose");
conn_wire_dia = 3.7 + tolerance("friction");

button_w = 27.4 + tol;
button_l = 90.6 + tol;
// Shallower than the button's 14.25 so it stands proud enough to pinch back out
button_seat = 10;
button_block = button_seat + wall;
// Rounds the rim of the button holder, which is only a wall thick
edge_r = wall;
// Behind the puck, for pushing it back out
push_d = 14;

// Tallest case side-on (Ultra). The tongue bends back off the button holder, so the case
// can sit right down at the bend and still clear the button.
watch_h = 44;

width = button_l + wall*2;
c = cos(45);

// Origin of the sloped frame shared by the button and the charger: the lower front edge of
// the button pocket, on the face. u runs up the slope, v out of the face. Placed so the
// button block's front meets the lip and its bottom sits on the plate.
slope_x = -lip + c*wall;
slope_y = plate + c*(wall + button_block);

// Leaning further back than the button keeps the watch from tipping off, and stands the
// tongue up steeper on the bed so its underside prints at a gentler overhang
tilt = 60;
post_w = charger_dia + wall*2;
puck_u = watch_h/2;

function slope_point(u, v) = [slope_x + c*(u - v), slope_y + c*(u + v)];
// The tongue hinges off the top front edge of the button holder
pivot = slope_point(button_w + wall, 0);

// The tongue's round end is trimmed flat here, which leaves a wall past the puck pocket and
// gives it a flat to stand on when printed. The clip ends flush with it.
back = pivot.x + (puck_u + charger_dia/2)*sin(tilt) + charger_d*cos(tilt) + wall;

module clip_profile() {
  polygon(polyRound([
    [-lip, -desk_gap - jaw, 2],
    [back, -desk_gap - jaw, 0],
    [back, -desk_gap,       1],
    [0,    -desk_gap,       0],
    [0,    0,               0],
    [back, 0,               1],
    [back, plate,           1],
    [-lip, plate,           0],
  ], fn=10));
}

module button_holder() {
  hull() {
    translate([slope_x, slope_y, 0])
    rotate(45)
    hull() {
      translate([-wall, -button_block, 0])
      cube([button_w + wall*2, button_block - edge_r, width]);

      for (u = [-wall + edge_r, button_w + wall - edge_r], z = [edge_r, width - edge_r]) {
        translate([u, -edge_r, z])
        sphere(r=edge_r);
      }
    }

    translate([-lip, 0, 0])
    cube([lip, plate, width]);
  }
}

// Printed on its back, the holder's lowest point is its top back edge, which would start in
// mid-air. These fill under it at 45° down to the plate so it grows off the plate instead.
// They stop either side of the tongue to leave the cable and band clear behind it.
module holder_ramps() {
  top = slope_point(button_w + wall, -button_block);
  side = width/2 - post_w/2;

  for (z = [0, width - side]) {
    translate([0, 0, z])
    linear_extrude(side)
    polygon([
      slope_point(-wall, -button_block),
      top,
      [top.x + top.y - plate, plate],
    ]);
  }
}

// Points down the tongue at 45°, which is the side that faces the bed when printed, so the
// round holes in the tongue print without a flat ceiling
module teardrop(d) {
  hull() {
    circle(d=d);

    rotate(135)
    square(d/2);
  }
}

module on_tongue() {
  translate([pivot.x, pivot.y, width/2])
  rotate(90 - tilt)
  children();
}

// Narrow enough for a closed band to slide over the round end and wrap around it
module post() {
  on_tongue()
  translate([0, -button_block, 0])
  rotate([-90, 0, 0])
  linear_extrude(button_block)
  hull() {
    translate([puck_u, 0])
    circle(d=post_w);

    translate([0, -post_w/2])
    square([puck_u, post_w]);
  }
}

// The cable leaves the puck's edge down the tongue into a slot cut through it, so it presses
// in from the front and comes out the back at the top of the button holder.
module cable_path() {
  on_tongue() {
    translate([puck_u, rerr, 0])
    rotate([90, 0, 0])
    linear_extrude(button_block + rerr2)
    teardrop(push_d);

    // Pointed at its lower end for the same reason as the teardrops
    translate([0, rerr, 0])
    rotate([90, 0, 0])
    linear_extrude(button_block + rerr2)
    polygon([
      [0,                 0],
      [conn_wire_dia/2,   -conn_wire_dia/2],
      [puck_u,            -conn_wire_dia/2],
      [puck_u,            conn_wire_dia/2],
      [conn_wire_dia/2,   conn_wire_dia/2],
    ]);
  }
}

module desk_watch_charger() {
  difference() {
    intersection() {
      union() {
        linear_extrude(width)
        clip_profile();

        button_holder();
        holder_ramps();
        post();
      }

      translate([-back, -back, -rerr])
      cube([back*2, back*3, width + rerr2]);
    }

    translate([slope_x, slope_y, wall])
    rotate(45)
    translate([0, -button_seat, 0])
    cube([button_w, button_seat + 10, button_l]);

    on_tongue()
    translate([puck_u, rerr, 0])
    rotate([90, 0, 0])
    linear_extrude(charger_d + rerr)
    teardrop(charger_dia);

    cable_path();
  }
}

// Printed on its back: the tongue's trimmed end, the plate and the jaw all stand flat on the
// bed. The tongue's underside is a 30° overhang, the ramps and holder grow off the plate and
// tongue at 45°, and the lip bridges the desk gap at the top.
translate([0, 0, back])
rotate([0, 90, 0])
desk_watch_charger();
