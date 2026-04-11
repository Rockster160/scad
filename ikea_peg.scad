// -----------------------------------------------------------------------------
// SKÅDIS candy-cane clip(s) generator (standalone posts, no connecting body)
// Purpose: place clip(s) at correct spacing; each cane can span multiple cells
// Grid: X = across board, Y = up the board, Z = out from board
// -----------------------------------------------------------------------------

// --- Board/grid
pitch_x = 40;         // horizontal c-c spacing (mm)
pitch_y = 40;         // vertical cell height (mm)

// --- Cane geometry
rod_r       = 2.6;    // round rod radius
stem_clear  = 6;      // gap from board surface to start of cane (Z)
cane_offset = 8;      // distance cane stands off from board (Z to cane center)
hook_R      = 10;     // hook bend radius (centerline)
hook_angle  = 160;    // degrees of the bend (100..180 typical)

// --- Anti-rotation nub
nub_w = 3.4;          // width (X)
nub_h = 2.0;          // height (Y)
nub_t = 1.6;          // thickness (Z)
nub_y = 8;            // distance above base (Y)
nub_z = 1.8;          // how far it sticks out from board (Z)

// --- Public API --------------------------------------------------------------
// Single cane spanning `height` cells
module peg_clip(height=1) {
  cane(height);
  nub();
}

// N canes across, each spanning `height` cells; nothing is joined
module peg_clips(nx=1, height=1, origin=[0,0,0]) {
  translate(origin) {
    for (ix = [0:nx-1])
      translate([ix*pitch_x, 0, 0])
        peg_clip(height);
  }
}

// --- Internals ---------------------------------------------------------------
module cane(height) {
  stem_len = height*pitch_y;        // up the board
  stem_z   = stem_clear + rod_r;    // lift off the board so it clears

  // straight stem along +Y
  translate([0, 0, stem_z])
    rotate([-90, 0, 0])
      cylinder(h=stem_len, r=rod_r, $fn=64);

  // hook bending out from the board near the top
  // build donut arc in XY about Z, then rotate axis Z->X so arc lies in YZ
  translate([0, stem_len, cane_offset])
    rotate([0, 90, 0])
      rotate_extrude(angle=hook_angle, $fn=80)
        translate([hook_R, 0, 0])
          circle(r=rod_r, $fn=48);
}

// small stop tab to resist rotation in the slot
module nub() {
  translate([-nub_w/2, nub_y - nub_h/2, nub_z])
    cube([nub_w, nub_h, nub_t], center=false);
}

// --- Examples ---------------------------------------------------------------
// Single 1-cell cane at origin:
// peg_clip();

// Two clips, each 1 cell tall:
// peg_clips(2);

// Three clips across, each 2 cells tall:
// peg_clips(3, 2);
