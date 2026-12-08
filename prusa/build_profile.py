#!/usr/bin/env python3
"""Build standalone PrusaSlicer configs for the Ender-3 from the bundled
Creality vendor profile, with the settings carried over from Cura.

    ./build_profile.py            # writes keycap-fast.ini and keycap-fine.ini

The output .ini files are self-contained -- that is the whole point, and the
reason this works from a terminal when Cura does not. Slice with:

    prusa-slicer --export-gcode --load prusa/keycap-fast.ini -o out.gcode key.stl
"""
import os, subprocess, sys

HERE   = os.path.dirname(os.path.abspath(__file__))
PS_APP = "/Applications/PrusaSlicer.app/Contents/MacOS/PrusaSlicer"
BUNDLE = "/Applications/PrusaSlicer.app/Contents/Resources/profiles/Creality.ini"
PRINTER = "Creality Ender-3 (0.4 mm nozzle)"
FILAMENT = "Generic PLA @CREALITY"

# Carried over from the Cura setup: definition_changes/Creality+Ender-3...cfg
# for the start gcode, creality_base.def.json for the end gcode, and the
# measured values from previously sliced gcode (200/50, 5mm retract @ 45mm/s).
# Cura's {material_*} placeholders become PrusaSlicer's [first_layer_*].
START_GCODE = r"""; Ender 3 Custom Start G-code
M140 S[first_layer_bed_temperature] ; Start bed heating
M104 S[first_layer_temperature] ; Start hotend heating (non-blocking)
G92 E0 ; Reset Extruder
G28 ; Home all axes
G1 Z5.0 F3000 ; Lift Z
G1 X0.1 Y20 F3000 ; Move to purge position
M190 S[first_layer_bed_temperature] ; Wait for bed temp
M109 S[first_layer_temperature] ; Wait for hotend temp
M117 print_starting ; Preheat done, starting actual print
G1 X0.1 Y20 Z0.3 F5000.0 ; Move to start position
G1 X0.1 Y200.0 Z0.3 F1500.0 E15 ; Draw the first line
G1 X0.4 Y200.0 Z0.3 F5000.0 ; Move to side a little
G1 X0.4 Y20 Z0.3 F1500.0 E30 ; Draw the second line
G92 E0 ; Reset Extruder
G1 Z2.0 F3000 ; Lift to prevent scratching
G1 X5 Y20 Z0.3 F5000.0 ; Move over to prevent blob squish"""

END_GCODE = r"""G91 ;Relative positioning
G1 E-2 F2700 ;Retract a bit
G1 E-2 Z0.2 F2400 ;Retract and raise Z
G1 X5 Y5 F3000 ;Wipe out
G1 Z10 ;Raise Z more
G90 ;Absolute positioning
G1 X0 Y220 ;Present print
M106 S0 ;Turn-off fan
M104 S0 ;Turn-off hotend
M140 S0 ;Turn-off bed
M84 X Y E ;Disable all steppers but Z"""

COMMON = {
    # machine, from Cura's machine_width / machine_depth = 220
    "bed_shape":                 "0x0,220x0,220x220,0x220",
    "max_print_height":          "250",
    "start_gcode":               START_GCODE.replace("\n", r"\n"),
    "end_gcode":                 END_GCODE.replace("\n", r"\n"),
    # measured out of your own sliced gcode
    "temperature":               "200",
    "first_layer_temperature":   "200",
    "bed_temperature":           "50",
    "first_layer_bed_temperature": "50",
    "retract_length":            "5",
    "retract_speed":             "45",
    # relative E makes the gcode far easier to post-process
    "use_relative_e_distances":  "1",
    "brim_type":                 "outer_only",
    "brim_width":                "0",
    # keep the layer time up on small parts so the top does not slump
    "slowdown_below_layer_time": "10",
    "min_print_speed":           "10",
}

# Speeds from the Cura HighSpeed profile: print 80, wall 60, top/bottom 45,
# first layer 40. Shared by everything.
SPEEDS = {
    "perimeter_speed":           "60",
    "external_perimeter_speed":  "40",
    "infill_speed":              "80",
    "solid_infill_speed":        "60",
    "top_solid_infill_speed":    "45",
    "first_layer_speed":         "40",
}

# General-purpose: anything that is not a keycap. No skirt -- START_GCODE
# already draws two full-length prime lines up the left of the bed, so a skirt
# only adds a loop to cut off a part that asked for no brim. Put it back for one
# print with --skirts 1. Ordinary infill, supports available but off.
GENERAL = dict(COMMON, **SPEEDS, **{
    "skirts":                    "0",
    "skirt_distance":            "3",
    "fill_density":              "15%",
    "support_material":          "0",
    # PrusaSlicer's own 1.5mm leaves a raft barely wider than the part
    "raft_expansion":            "5",
    # A full layer's gap off the raft. PrusaSlicer's own 0.1mm welds PLA to it.
    "raft_contact_distance":     "0.2",
})

# The two profiles differ only in resolution. Speeds come from your Cura
# HighSpeed profile: print 80, wall 60, top/bottom 45, first layer 40.
# Keycaps: no skirt (nothing needs priming), light infill, and no brim -- the
# stem is held down by sacrificial tabs in the geometry instead. See stem_tabs.
FAST = dict(COMMON, **SPEEDS, **{
    "skirts":                    "0",
    "fill_density":              "10%",
})

# Upper half of a split print. It is not printed on a bed -- it lands on top of
# the fast half -- so everything bed-related has to go: no skirt, no brim, no
# elephant-foot compensation, and no bottom solid layers (the half below it is
# already solid there). first_layer_height must equal layer_height so the
# layers land on a predictable grid for the splicer.
UPPER = dict(COMMON, **{
    "perimeter_speed":           "25",
    "external_perimeter_speed":  "18",
    "infill_speed":              "35",
    "solid_infill_speed":        "25",
    "top_solid_infill_speed":    "18",
    "first_layer_speed":         "18",
    "first_layer_height":        "0.1",
    "first_layer_temperature":   "200",
    "first_layer_bed_temperature": "50",
    "skirts":                    "0",
    "brim_width":                "0",
    "elefant_foot_compensation": "0",
    "bottom_solid_layers":       "0",
    "fill_density":              "10%",
})

FINE = dict(FAST, **{
    "perimeter_speed":           "25",
    "external_perimeter_speed":  "18",
    "infill_speed":              "35",
    "solid_infill_speed":        "25",
    "top_solid_infill_speed":    "18",
})


def resolve(print_preset):
    out = subprocess.run(
        [sys.executable, os.path.join(HERE, "resolve_bundle.py"),
         BUNDLE, PRINTER, print_preset, FILAMENT],
        capture_output=True, text=True, check=True).stdout
    return dict(l.split(" = ", 1) for l in out.splitlines() if " = " in l)


def build(name, print_preset, overrides, layer_height):
    base = subprocess.run([PS_APP, "--save", "/dev/stdout"],
                          capture_output=True, text=True).stdout
    cfg = dict(l.split(" = ", 1) for l in base.splitlines() if " = " in l)
    cfg.update(resolve(print_preset))
    cfg.update(overrides)
    cfg["layer_height"] = layer_height
    path = os.path.join(HERE, name)
    with open(path, "w") as f:
        f.write(f"# generated by build_profile.py -- do not hand-edit\n")
        for k in sorted(cfg):
            f.write(f"{k} = {cfg[k]}\n")
    print(f"wrote {path}  ({len(cfg)} settings, layer_height={layer_height})")


# General profiles, named by layer height. prusa/slice.py takes these by name.
GENERAL_PROFILES = [
    ("draft",  "0.28 mm SUPERDRAFT (0.4 mm nozzle) @CREALITY", "0.28"),
    ("normal", "0.20 mm NORMAL (0.4 mm nozzle) @CREALITY",     "0.20"),
    ("fine",   "0.12 mm DETAIL (0.4 mm nozzle) @CREALITY",     "0.12"),
    ("ultra",  "0.10 mm HIGHDETAIL (0.4 mm nozzle) @CREALITY", "0.10"),
]

if __name__ == "__main__":
    for name, preset, lh in GENERAL_PROFILES:
        build(f"ender3-{name}.ini", preset, GENERAL, lh)

    build("keycap-fast.ini", "0.28 mm SUPERDRAFT (0.4 mm nozzle) @CREALITY", FAST, "0.28")
    build("keycap-fine.ini", "0.10 mm HIGHDETAIL (0.4 mm nozzle) @CREALITY", FINE, "0.10")
    build("keycap-upper.ini", "0.10 mm HIGHDETAIL (0.4 mm nozzle) @CREALITY", UPPER, "0.10")
