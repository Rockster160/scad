#!/usr/bin/env python3
"""Shared helpers for the G-code post-processing scripts.

Imported by prusa/splice.py and by keycap_gcode.py at the repo root.
"""
import re

TIME_RE = re.compile(r"^; estimated printing time \(normal mode\) = (.*)$")

# --- durations -------------------------------------------------------------

def parse_time(text):
    """PrusaSlicer writes e.g. '1h 23m 4s'. -> seconds, or None."""
    parts = re.findall(r"(\d+)([hms])", text)
    if not parts:
        return None
    return sum(int(n) * {"h": 3600, "m": 60, "s": 1}[u] for n, u in parts)


def fmt_time(secs):
    h, rem = divmod(int(secs), 3600)
    m, s = divmod(rem, 60)
    return (f"{h}h " if h else "") + (f"{m}m " if h or m else "") + f"{s}s"


def duration_tag(secs):
    """Filename tag in the existing convention: 1H26M, 13H2M, 52M.

    Minutes round UP. The tag is read as an ETA, and a print that says 32M and
    takes 32m50s reads as late; one that says 33M does not.
    """
    total_min = -(-int(secs) // 60)          # ceil without importing math
    h, m = divmod(total_min, 60)
    return f"{h}H{m}M" if h else f"{m}M"


def find_time(lines):
    for l in lines:
        m = TIME_RE.match(l.rstrip("\n"))
        if m:
            return parse_time(m.group(1))
    return None


# --- pausing ---------------------------------------------------------------

PAUSE_STYLES = ("none", "m600", "m0", "m25")

PAUSE_HELP = """\
none  DEFAULT. No filament change at all -- a single-colour print. Use while
      iterating on fit; switch to m0 when you actually want two colours.

m600  Marlin's filament-change command; parks, unloads and prompts by itself,
      which is the cleanest swap WHEN SUPPORTED. Needs firmware built with
      ADVANCED_PAUSE_FEATURE. Stock Creality firmware does not have it and
      ignores the command silently -- the print runs straight through in one
      colour, which is exactly what happened here.
m0    DEFAULT. Writes the park/retract/resume moves itself and waits on M0 for
      the LCD knob. Needs no special firmware beyond a display, which the
      Ender-3 has.
m25   Same moves, but pauses with M25 for hosts that intercept it (OctoPrint's
      pause). Use if you drive the printer over USB rather than SD.
"""


def extrusion_mode(lines):
    """Last extrusion mode set before this point: 'relative', 'absolute'.

    Cura defaults to absolute (M82); the PrusaSlicer keycap profiles use
    relative (M83). Retract/prime moves are written relative either way, so
    the block has to switch and switch back.
    """
    mode = "absolute"
    for l in lines:
        c = l.split(";")[0].strip()
        if c.startswith("M83"):
            mode = "relative"
        elif c.startswith("M82"):
            mode = "absolute"
    return mode


def pause_block(style, park=(10, 10), lift=15, retract=5, note="",
                mode="relative", purge=60, wipe=15):
    """G-code that stops the print for a filament swap and resumes cleanly.

    `mode` is the extrusion mode in effect at the insertion point -- pass what
    extrusion_mode() reports. The retract and prime are always written as
    relative moves and the original mode is restored afterwards.

    Two things this has to get right, both learned the hard way:

    PURGE. After a swap the nozzle is full of the old colour, and whatever the
    user pulled out by hand. Priming back the 5mm we retracted is nowhere near
    enough -- the print resumes extruding nothing and the nozzle just scrapes
    across the surface until it happens to prime itself. So purge properly at
    the park position, then wipe away from the blob.

    Z. Do NOT restore Z here. The layer change that follows sets it absolutely.
    Lifting by +15 and dropping by -15 looks symmetrical, but if the firmware
    parks and restores on its own the two stack and drive the nozzle into the
    print.
    """
    if style == "none":
        return []

    tag = f"; {note}\n" if note else ""
    if style == "m600":
        return [tag, "M600\n"]

    enter = [] if mode == "relative" else ["M83 ; relative E for the swap\n"]
    leave = [] if mode == "relative" else ["M82 ; back to absolute E\n"]
    wait = ("M25 ; pause -- the host resumes this one\n" if style == "m25"
            else "M0 Swap filament then click\n")

    return [
        tag,
        *enter,
        f"G1 E-{retract} F2700 ; retract before parking\n",
        "G91 ; relative\n",
        f"G1 Z{lift} F1200 ; lift clear of the print\n",
        "G90 ; absolute\n",
        f"G1 X{park[0]} Y{park[1]} F6000 ; park away from the part\n",
        "M117 Swap filament\n",
        wait,
        "M117 Purging\n",
        f"G1 E{purge} F300 ; push the old colour out, slowly\n",
        f"G1 E-{retract} F2700 ; retract to travel off the blob\n",
        f"G1 X{park[0] + wipe} Y{park[1]} F3000 ; wipe clear of it\n",
        f"G1 E{retract} F2700 ; back to the pre-pause state\n",
        "M117 Resuming\n",
        *leave,
        "; Z is left where it is -- the layer change below restores it\n",
    ]
