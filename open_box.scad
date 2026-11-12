include <support/vars.scad>
include <support/in_to_mm.scad>
include <support/roundedcube.scad>

wall = wall_size("paper");
tol = 1.5; // Add 1.5mm to the edges of cards

doround=!$preview;
// doround=false;
// doround=true;

module outer_box(w, d, h) {
  difference() {
    roundedcube([w, d, h], radius=2, doround=doround);

    translate([wall, wall, wall])
    roundedcube([w - wall*2, d - wall*2, h+5], radius=2, doround=doround);
  }
}

// Measure edge to edge lightly, use actual w/d for card size.
// Measure height without pressing. Recommended to add 5 to height for clearance.
// Height is given manually for granular control. (Fitting into box)
module card_box(w, d, h) {
  padding = 1.5;
  inner_box(w + padding*2, d + padding*2, h);
}

module inner_box(w_mm, d_mm, h_mm) {
  outer_box(w_mm + wall*2, d_mm + wall*2, h_mm + wall);
}

module inner_box_in_inches(w_in, d_in, h_in) {
  w = in_to_mm(w_in) + wall*2;
  d = in_to_mm(d_in) + wall*2;
  h = in_to_mm(h_in) + wall;

  outer_box(w, d, h);
}

module outer_box_in_inches(w_in, d_in, h_in) {
  w = in_to_mm(w_in);
  d = in_to_mm(d_in);
  h = in_to_mm(h_in);

  outer_box(w, d, h);
}

// Add 1.5mm for cards!

// inner_box_in_inches(5, 2, 1);
// inner_box(45, 68, 30); // Spirits of the Forest
// inner_box(65, 90, 12); // Little Epic Big Cards
// inner_box(43, 65, 12); // Little Epic Small Cards
// inner_box(88, 176, 15); // Popcorn Flavors
// echo(str("width = ", tray_width));
// echo(str("length = ", in_to_mm(6)));
// tray_width = in_to_mm(8 + 7/8); // 225
// tray_length = 150; // 6in
// segment = 75 - 0.5;

// tray_height = 30;
// segment = (tray_length/4) - 0.5;
// outer_box(segment, segment, tray_height/2); // Game boxes
// # square([tray_width, tray_length]);

// card_box(57, 87.5, 30 + 10); // Sequence Deck
// card_box(57, 87.5, 39); // WyrmSpan Deck (Half)

// All of the above did NOT have the `tol` built in.

// 52.1 45.7 19.4 - achievements
// card_box(52.5, 46, 20 + 5); // WyrmSpan Achievements
// 57 57 27 - caves
// card_box(57, 57, 27 + 12); // WyrmSpan Caves
