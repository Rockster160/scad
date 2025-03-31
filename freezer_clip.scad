// include <support/roundedcube.scad>
include <support/in_to_mm.scad>
include <support/vars.scad>

function in(inches) = in_to_mm(inches);

tol = tolerance("friction");

cube([in(2), in(2), 10]);
