// One numbered tree, its number cut into the bottom so it reads with the tree turned over.
// The tree itself is the downloaded model, centered on the origin and saved to stls/.

number = 1;
// "tree" is the finished piece; "bottom" shows the engraving from below
part = "tree";

tree = "stls/xmas_tree.stl";
// Flat part of the base, inside the rounded bottom edge
base_r = 5.88;
// Three layers at 0.2, deep enough to read and to take a paint wash
depth = 0.6;
font = "Liberation Sans:style=Bold";
// Three digits have to fit across the base with a wall either side
size = number >= 100 ? 3.8 : 4.8;

// Read upside down, these turn into another number on the plate, so they get a bar under
// them the way dice and pool balls mark 6 and 9
function flips(n) = (
  let(
    digits = str(n),
    turned = [for (i = [len(digits) - 1:-1:0]) turn(digits[i])],
    valid = len([for (d = turned) if (d == "x") d]) == 0
  )
  valid && turned[0] != "0" && join(turned) != digits
);
function turn(d) = d == "6" ? "9" : d == "9" ? "6" : search(d, "018") ? d : "x";
function join(list, i=0) = i >= len(list) ? "" : str(list[i], join(list, i + 1));

module label() {
  mirror([1, 0, 0]) {
    text(str(number), size = size, font = font, halign = "center", valign = "center");
    if (flips(number))
      translate([0, -size * 0.8]) square([size * 1.2, size * 0.18], center = true);
  }
}

module numbered_tree() {
  difference() {
    import(tree);
    translate([0, 0, -1]) linear_extrude(depth + 1) label();
  }
}

if (part == "tree") numbered_tree();
else if (part == "bottom") rotate([180, 0, 0]) numbered_tree();
