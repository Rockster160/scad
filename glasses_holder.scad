include <support/vars.scad>
include <support/countersink.scad>
include <support/polyround.scad>

// Wall-mounted glasses/shades holder
// Serpentine S-bend design — glasses hang by the temple arm
// over each hook, perpendicular to wearing orientation

pairs = 4;            // Number of pairs to hold
hook_depth = 25;      // How far each hook extends from wall
hook_spacing = 60;    // Vertical center-to-center between hooks
thickness = wall_size("strong");
width = 25;           // Width of holder
mount_h = 12;         // Extra height at top for nail mount
bend_r = 5;           // Fillet radius on bends

module glasses_holder() {
  total_h = mount_h + pairs * hook_spacing + mount_h;

  difference() {
    linear_extrude(width)
    polygon(polyRound(concat(
      // Mount plate top
      [
        [0, total_h, 0],
        [thickness, total_h, 0],
        [thickness, total_h - mount_h, bend_r],
      ],
      // Outer edge zigzag (going down)
      [for (i = [0:pairs-1]) each [
        [hook_depth, total_h - mount_h - i * hook_spacing - hook_spacing / 2, bend_r],
        [thickness, total_h - mount_h - (i + 1) * hook_spacing, bend_r],
      ]],
      // Mount plate bottom
      [
        [thickness, 0, 0],
        [0, 0, 0],
        [0, mount_h, bend_r],
      ],
      // Inner edge zigzag (going up)
      [for (i = [0:pairs-1]) each [
        [hook_depth - thickness, mount_h + (i + 0.5) * hook_spacing, bend_r],
        [0, mount_h + (i + 1) * hook_spacing, bend_r],
      ]]
    ), fn=20));

    // Drywall countersink — top mount (flush with outer face)
    translate([thickness, total_h - mount_h / 2, width / 2])
    rotate([0, 90, 0])
    drywall_countersink(d=1);

    // Drywall countersink — bottom mount (flush with outer face)
    translate([thickness, mount_h / 2, width / 2])
    rotate([0, 90, 0])
    drywall_countersink(d=1);
  }
}

glasses_holder();
