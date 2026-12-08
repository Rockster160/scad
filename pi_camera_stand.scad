include <support/vars.scad>

$fn = $preview ? 30 : 100;

// Modeled standing on the desk: x runs toward the printer, y is up from the desk, z runs across
// the camera.

// Loose enough that a draft print still takes the board
fit = 0.8;

// Raspberry Pi Camera v1.3, slid in from the side so its top and bottom edges run in slots
board_w = 25 + fit;
board_h = 24;
slot_h = board_h + fit;
board_t = 1 + fit;
// Up from the board's bottom edge, level with the lower pair of holes
lens_u = 9.5;
// Clears the ribbon socket and the small parts on the back
back_gap = 4;
ribbon_w = 16 + 2;
// How far the frame reaches over the board's top and bottom edges, clear of the camera's own
// flex connector along the top. Measured from the board resting on the bottom slot.
ledge = 1.2;

// Lens a little above the bed, looking down onto it from beside the printer
lens_h = 110;
look_down = 20;

post_t = wall_size("strong");
base_t = wall_size("strong");
base_w = 50;
base_margin = 10;
corner_r = 5;

// Closed on one side only, which is where the board slides in up to
head_w = board_w + wall;
front = board_t + wall;
top = slot_h + wall;
depth = front + back_gap;
// The frame's underside slopes back to the post at 45° to the desk, which stiffens the joint
taper = depth*tan(45 + look_down);

// The camera's own frame: n runs out of the lens, u up the board, from the board's back bottom edge
origin = [0, lens_h - lens_u*cos(look_down)];
function head_point(n, u) = origin + [
  n*cos(look_down) + u*sin(look_down),
  -n*sin(look_down) + u*cos(look_down),
];

// Far enough down the post to pass below the desk, where it's trimmed flat
u_floor = -origin.y/cos(look_down) - post_t*2;

module on_head() {
  translate([origin.x, origin.y, 0])
  rotate(-look_down)
  children();
}

module side_profile() {
  intersection() {
    union() {
      polygon([
        head_point(-back_gap - post_t, u_floor),
        head_point(-back_gap,          u_floor),
        head_point(-back_gap,          top),
        head_point(-back_gap - post_t, top),
      ]);

      polygon([
        head_point(-back_gap - post_t, -wall - taper),
        head_point(-back_gap,          -wall - taper),
        head_point(front,              -wall),
        head_point(front,              top),
        head_point(-back_gap - post_t, top),
      ]);
    }

    translate([-lens_h*2, 0])
    square(lens_h*4);
  }
}

// Runs out to one side of the post only, so the post's side and the base's edge share the bed.
// Only the far corners are rounded, since a rounded corner on the bed would overhang.
module base() {
  post_back = -back_gap - post_t;
  back_x = head_point(post_back, (post_back*sin(look_down) - origin.y)/cos(look_down)).x;
  front_x = head_point(front, top).x;
  length = front_x - back_x + base_margin*2;

  hull() {
    translate([back_x - base_margin, 0, 0])
    cube([length, base_t, rerr]);

    for (x = [back_x - base_margin + corner_r, front_x + base_margin - corner_r]) {
      translate([x, 0, base_w - corner_r])
      rotate([-90, 0, 0])
      cylinder(r=corner_r, h=base_t);
    }
  }
}

// Everything here runs straight through from the closed side, so it prints as plain walls
module pocket() {
  big = top*2;

  on_head() {
    translate([0, 0, wall])
    cube([board_t, slot_h, big]);

    translate([board_t - rerr, ledge, wall])
    cube([big, board_h - ledge*2, big]);

    // Open at the bottom, where the ribbon socket sits against the post
    translate([-back_gap, 0, wall])
    cube([back_gap + rerr, board_h - ledge, big]);

    // From the middle of the board out to the open side, so the board slides in with the ribbon
    // plugged in and the ribbon drops out the bottom down the post
    translate([-back_gap, -big, wall + board_w/2 - ribbon_w/2])
    cube([back_gap + board_t, big + rerr, big]);
  }
}

module pi_camera_stand() {
  difference() {
    union() {
      linear_extrude(head_w)
      side_profile();

      base();
    }

    pocket();
  }
}

// Printed on its side as modeled, lying on the closed side of the frame with the base's edge
pi_camera_stand();
