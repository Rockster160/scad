include <../open_box.scad>

in = 25.4;

full_box_w = 10.125 * in;   // 257.175
full_box_l = 10.125 * in;   // 257.175
full_box_h =  1.875 * in;   //  47.625

tol = 0.6;
wall = 0.6;

// container =

box = [
  (full_box_w / 3) - (wall*2) - tol,
  (full_box_w / 3) - (wall*2) - tol,
  (full_box_h / 2) - (wall*2) - tol
];


card_box(box.x, box.y, box.z);
