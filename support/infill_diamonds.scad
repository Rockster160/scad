use <polyround.scad>

// diamond_size = 20;
// r = 50;
// add_infill_diamonds(wall*2, r*2, r*2, diamond_size, diamond_size, wall)
// circle(r);

module add_infill_diamonds(b=10, w=100, h=100, dw=5, dh=5, s=1, center=false, preview=false) {
  // b = border width
  if (preview) {
    children();
  } else {
    difference() {
      children();
      offset(delta=-b) children();
    }
    intersection() {
      children();
      translate([center ? 0 : w/2 + 0.2, center ? 0 : h/2 + 0.2, 0]) {
        difference() {
          square([w, h], center=true);
          infill_diamonds(w/dw, h/dh, dw, dh, s);
        }
      }
    }
  }
}

module diff_infill_diamonds(b=10, w=100, h=100, dw=5, dh=5, s=1, center=false, preview=false) {
  // b = border width
  if (!preview) {
    translate([center ? 0 : w/2, center ? 0 : h/2, 0])
      infill_diamonds(w/dw, h/dh, dw, dh, s);
  }
}

module diamond(px, py, nx, ny) {
  // doround=false;
  doround=true;
  points = [
    px != "" ? [px, 0, 1] : [],
    py != "" ? [0, py, 1] : [],
    nx != "" ? [nx, 0, 1] : [],
    ny != "" ? [0, ny, 1] : []
  ];

  if (doround) {
    filtered_points = [for (p=points) if (len(p) > 0) p];
    polygon(polyRound(filtered_points));
  } else {
    filtered_points = [for (p=points) if (len(p) > 0) [p.x, p.y]];
    polygon(filtered_points);
  }
}

module infill_diamonds(x=1, y=1, w=10, h=20, s=1) {
  // x = Number of diamonds towards X direction
  // y = Number of diamonds towards Y direction
  // w = Width of each diamond
  // h = Height of each diamond
  // s = Space/padding between diamonds
  ws = w + s; // ws = Width of each diamond + space
  hs = h + s; // hs = Height of each diamond + space
  px = w/2; // px = Positive X
  py = h/2; // py = Positive Y
  nx = -w/2; // nx = Negative X
  ny = -h/2; // ny = Negative Y

  translate([(-ws/2) * (x-1), (-hs/2) * (y-1), 0]) {
    for (i=[0:x-1]) {
      for (j=[0:y-1]) {
        translate([i*ws, j*hs, 0])
        diamond(px, py, nx, ny);

        if (i < x-1 && j < y-1) { // Middles
          translate([i*ws + ws/2, j*hs + hs/2, 0])
          diamond(px, py, nx, ny);
        }

        if (i == 0) { // Left side
          if (j == 0) { // Bottom Left Corner
            translate([-ws/2, -hs/2, 0])
            diamond(px, py, 0, "");
          }
          if (j == y-1) { // Top Left Corner
            translate([-ws/2, j*hs + hs/2, 0])
            diamond(px, 0, "", ny);
          } else if (j < y-1) { // Left Middle Rows
            translate([-ws/2, j*hs + hs/2, 0])
            diamond(px, py, 0, ny);
          }
        }
        if (i == x-1) { // Right Side
          if (j == 0) { // Bottom Right Corner
            translate([i*ws + ws/2, -hs/2, 0])
            diamond(0, py, nx, "");
          }
          if (j < y-1) { // Right Middle Edges
            translate([i*ws + ws/2, j*hs + hs/2, 0])
            diamond("", py, nx, ny);
          } else if (j == y-1) { // Top Right Corner
            translate([i*ws + ws/2, j*hs + hs/2, 0])
            diamond("", 0, nx, ny);
          }
        }
        if (j == 0 && i < x-1) {
          // Bottom Row Middles
          translate([i*ws + ws/2, -hs/2, 0])
          diamond(px, py, nx, "");
        }
        if (j == y-1 && i < x-1) {
          // Top Row Middles
          translate([i*ws + ws/2, j*hs + hs/2, 0])
          diamond(px, "", nx, ny);
        }
      }
    }
  }
}
