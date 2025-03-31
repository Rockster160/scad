include <support/vars.scad>
include <support/linepath.scad>
// include <support/arc.scad>
include <support/polyround.scad>
// include <support/roundedcube.scad>

depth=45;
width=55; // Probably more like 60
pouch=20;
pocket=25;
box=50;

$fn=100;

// Parametric couch pouch
// hook_depth: vertical drop of hook (mm)
// couch_ledge: radius of hook (mm) matching couch ledge thickness
// pocket_depth: vertical depth of pocket (mm)
// pocket_width: horizontal width of pocket (mm)
// wall: wall thickness (mm)
// thickness: extrusion thickness (mm)

module outline() {
  path(polyRound([
    [0, 0, 0],
    [0, depth, width/2],
    [width, depth, width/2],
    [width, -pouch, pocket/2],
    [width+pocket, -pouch, pocket/2],
    [width+pocket, depth-pocket, 0],
  ]), wall);
}

module pocketWall() {
  translate([width+pocket/2, -pocket/2 + 5, 0])
  circle(pocket/2);

  translate([width+pocket/2, pouch/2-2, 0])
  square([pocket, pocket], center=true);
}

linear_extrude(wall)
pocketWall();

translate([0, 0, box-wall])
linear_extrude(wall)
pocketWall();

linear_extrude(box)
outline();
