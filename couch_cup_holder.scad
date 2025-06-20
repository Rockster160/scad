include <support/vars.scad>
include <support/linepath.scad>
// include <support/arc.scad>
include <support/polyround.scad>
// include <support/roundedcube.scad>

depth=45;
width=55;
pouch=60;
cup_size=90+wall*2;
pocket=cup_size;
box=cup_size;

$fn=100;


module outline() {
  path(polyRound([
    [0, 0, 0],
    [0, depth, width/2],
    [width, depth, width/2],
    [width, -pouch, 0],
    [width+pocket, -pouch, 0],
    [width+pocket, 0, 0],
  ]), wall);
}

module pocketWall() {
  translate([width-wall/2, -pouch, 0])
  square([cup_size, pouch]);
}

linear_extrude(wall)
pocketWall();

translate([0, 0, box-wall])
linear_extrude(wall)
pocketWall();

linear_extrude(box)
outline();
