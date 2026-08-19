inner_dia = 74.5;
outer_dia = 79.8;
outer_dia_base = 75.1;
cup_wall = 2.4;
depth = 94.65;
tol = 0.8;
insert_wall = 0.6;

// Inner diameter at the base, derived from the base outer diameter.
inner_dia_base = outer_dia_base - 2 * cup_wall;

$fn = 100;

module cupholder() {
  difference() {
    cylinder(h = depth, d1 = outer_dia_base, d2 = outer_dia);
    translate([0, 0, cup_wall])
    cylinder(h = depth, d1 = inner_dia_base, d2 = inner_dia);
  }
}

module cupholder_insert() {
  difference() {
    cylinder(h = depth + tol, d1 = inner_dia_base - tol, d2 = inner_dia - tol);
    translate([0, 0, insert_wall])
    cylinder(h = depth + tol, d1 = inner_dia_base - tol - insert_wall, d2 = inner_dia - tol - insert_wall);
  }
}

difference() {
  cupholder_insert();
  translate([0, 0, -2])
  cylinder(h = 5, d = 5);
}
