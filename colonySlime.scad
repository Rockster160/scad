// Water balloon / slime ball resting on a surface under its own weight.
// The top stays spherical; the bottom sags, flattens against the surface,
// and the sides bulge outward where the weight displaces volume downward.

/* ============ PARAMETERS ============ */

width = 20;

radius = 20;        // original sphere radius
squish = 8;         // mm of height lost to gravity sag (try 1–10)

// Face parameters
face_size    = 1.0;  // scale all face features uniformly
face_z_frac  = 0.52; // vertical position of face center (0=bottom, 1=top)
recess       = 1.0;  // depth of face features carved into surface (mm)

// Eye overrides (multiplied with face_size)
eye_scale    = 1.5;  // scale eye radius
eye_spacing_scale = 1.5; // scale distance between eyes
eye_z_offset = 3;    // mm to shift eyes up(+) or down(-) from face center
eye_recess   = 1.0; // eye-specific recess depth (mm)

// Mouth overrides (multiplied with face_size)
mouth_scale  = 1.0;  // scale mouth overall size
mouth_z_offset = 0;  // mm to shift mouth up(+) or down(-) from default
mouth_curve  = 0.5;  // smile curvature: >0 = smile, <0 = frown, 0 = flat
mouth_width  = 45;   // arc half-angle in degrees (wider = longer mouth)
mouth_recess = 1.0; // mouth-specific recess depth (mm)

// Crown parameters
crown_type    = "queen";  // "none", "king", "queen"
crown_width   = 10;     // crown diameter (mm)
crown_drop    = 1;      // mm from top of slime to bottom of crown band
crown_band_h  = 5;    // band height (mm)
crown_spike_h = 3;      // spike height (mm)
crown_front_spike_h = 4; // queen front spike height (mm)
crown_spikes  = 5;      // number of spikes
crown_wall    = 1.2;    // band wall thickness (mm)

/* ============ SLIME BODY ============ */

module slime_body(r=20, sq=8) {
    n = 300;
    target_h = 2 * r - sq;
    sz = target_h / (2 * r);
    sr = 1 / sqrt(sz);
    sag_strength = sq / r * 0.8;

    profile_pts = [for (i = [0:n])
        let(
            theta = 180 * i / n,
            x0 = r * sin(theta),
            z0 = r * (1 + cos(theta)),
            blend = pow((1 - cos(theta)) / 2, 1.5),
            z_sagged = z0 - (2 * r * sag_strength) * blend,
            t = (1 - cos(theta)) / 2,
            bulge = sin(pow(t, 3) * 180) * (sq / r) * 0.6,
            x_swelled = x0 * (1 + bulge),
            z_final = max(z_sagged, 0) * sz,
            x_final = x_swelled * sr
        )
        [x_final, z_final]
    ];

    profile = concat(profile_pts, [[0, 0]]);
    rotate_extrude($fn = 180)
        polygon(profile);
}

/* ============ SLIME FACE ============ */

// Approximate the slime surface radius at a given height.
// Uses the same profile math as the body so features sit flush.
function _slime_surface_r(r, sq, z_frac) =
    let(
        target_h = 2 * r - sq,
        sz = target_h / (2 * r),
        sr = 1 / sqrt(sz),
        // Invert z to find the corresponding theta on the sphere.
        // z_final = max(z0 - sag, 0) * sz  ≈  z0 * sz for the upper half.
        // For a rough estimate, treat it as a scaled sphere:
        z_abs = z_frac * target_h,
        z_sphere = z_abs / sz,                        // un-scale back
        cos_theta = (z_sphere / r) - 1,               // from z0 = r(1+cosθ)
        sin_theta = sqrt(max(0, 1 - cos_theta * cos_theta)),
        x0 = r * sin_theta,
        t = (1 - cos_theta) / 2,
        bulge = sin(pow(t, 3) * 180) * (sq / r) * 0.6
    )
    x0 * (1 + bulge) * sr;

module slime_face(r=20, sq=8, size=1, z_frac=0.52,
                   e_scale=1, e_spacing=1, e_z_off=0, e_recess=1,
                   m_scale=1, m_z_off=0, m_curve=1, m_width=35, m_recess=1) {
    h = 2 * r - sq;
    face_z = h * z_frac;

    // --- Eyes ---
    _eye_spacing = 5.5 * size * e_spacing;
    _eye_r       = 3.2 * size * e_scale;
    _eye_z       = face_z + e_z_off;
    _eye_surface = _slime_surface_r(r, sq, _eye_z / h);

    for (side = [-1, 1]) {
        translate([side * _eye_spacing, _eye_surface - _eye_r + e_recess, _eye_z])
            sphere(r = _eye_r, $fn = 64);
    }

    // --- Mouth ---
    _mouth_drop  = 5.5 * size * m_scale;
    _mouth_arc_r = 3.5 * size * m_scale;
    _mouth_thick = 0.7 * size * m_scale;
    _mouth_z     = face_z - _mouth_drop + m_z_off;
    _mouth_surface = _slime_surface_r(r, sq, _mouth_z / h);

    // m_curve controls direction & amount: positive = smile, negative = frown
    // The arc endpoints stay fixed; the curve bows up or down.
    steps = 16;
    translate([0, _mouth_surface - m_recess * 0.5, _mouth_z])
        rotate([90, 0, 0])
        for (i = [0:steps-1]) {
            a1 = -m_width + i * (2 * m_width / steps);
            a2 = -m_width + (i + 1) * (2 * m_width / steps);
            hull() {
                translate([_mouth_arc_r * sin(a1),
                           m_curve * (-_mouth_arc_r * cos(a1) + _mouth_arc_r), 0])
                    sphere(r = _mouth_thick, $fn = 24);
                translate([_mouth_arc_r * sin(a2),
                           m_curve * (-_mouth_arc_r * cos(a2) + _mouth_arc_r), 0])
                    sphere(r = _mouth_thick, $fn = 24);
            }
        }
}

/* ============ CROWNS ============ */

// Helper: builds a crown from a band + individual spikes.
// Each spike is intersected with the hollow ring so the inner wall
// always follows the cylinder (no overhangs). Supports per-spike heights.
module _crown(inner_r, wall, band_h, spike_heights, spikes) {
    outer_r = inner_r + wall;
    spike_angle = 360 / spikes;
    half = spike_angle / 2 * 0.85;  // spike base spans 85% of slot
    arc_steps = 6;

    // Band
    difference() {
        cylinder(r = outer_r, h = band_h, $fn = 72);
        translate([0, 0, -0.1])
            cylinder(r = inner_r, h = band_h + 0.2, $fn = 72);
    }

    // Spikes — each is intersection(ring, hull-cone)
    for (i = [0:spikes-1]) {
        a = i * spike_angle;
        sh = spike_heights[i];

        intersection() {
            // Hollow cylinder ensures curved inner wall
            difference() {
                cylinder(r = outer_r + 0.1, h = band_h + sh + 1, $fn = 72);
                translate([0, 0, -0.1])
                    cylinder(r = inner_r - 0.1, h = band_h + sh + 2, $fn = 72);
            }
            // Spike envelope: arc of spheres at base + peak sphere
            hull() {
                for (j = [0:arc_steps])
                    rotate([0, 0, a - half + j * 2 * half / arc_steps])
                        translate([inner_r + wall/2, 0, band_h - 0.1])
                            sphere(r = wall/2 + 0.2, $fn = 16);
                rotate([0, 0, a])
                    translate([inner_r + wall/2, 0, band_h + sh])
                        sphere(r = 0.4, $fn = 16);
            }
        }
    }
}

// King crown: wide, uniform spikes all around
module crown_king(r=20, sq=8, crown_r=10, drop=3, band_h=2.5,
                  spike_h=4, spikes=8, wall=1.2) {
    h = 2 * r - sq;
    crown_z = h - drop;

    spike_heights = [for (i = [0:spikes-1]) spike_h];

    translate([0, 0, crown_z])
        _crown(crown_r, wall, band_h, spike_heights, spikes);
}

// Queen crown: petite, tall front spike, shorter rear spikes.
module crown_queen(r=20, sq=8, crown_r=5, drop=3, band_h=2,
                   spike_h=4, front_spike_h=8, spikes=6, wall=1.0) {
    h = 2 * r - sq;
    crown_z = h - drop;

    // Front spike (index 0) faces +Y (same direction as face features).
    // Rotate the whole crown so spike 0 lands at 90° (+Y).
    spike_heights = [for (i = [0:spikes-1])
        (i == 0) ? front_spike_h : spike_h
    ];

    translate([0, 0, crown_z])
        rotate([0, 0, 90])
        _crown(crown_r, wall, band_h, spike_heights, spikes);
}

/* ============ ASSEMBLED SLIME ============ */

module slime(r=20, sq=8, size=1, z_frac=0.52,
             e_scale=1, e_spacing=1, e_z_off=0, e_recess=1,
             m_scale=1, m_z_off=0, m_curve=1, m_width=35, m_recess=1,
             c_type="none", c_w=20, c_drop=3, c_band_h=2.5,
             c_spike_h=4, c_front_spike_h=8, c_spikes=8, c_wall=1.2) {
    c_r = c_w / 2;
    difference() {
        union() {
            slime_body(r, sq);
            if (c_type == "king")
                crown_king(r, sq, c_r, c_drop, c_band_h, c_spike_h, c_spikes, c_wall);
            if (c_type == "queen")
                crown_queen(r, sq, c_r, c_drop, c_band_h, c_spike_h, c_front_spike_h,
                            c_spikes, c_wall);
        }
        slime_face(r, sq, size, z_frac,
                    e_scale, e_spacing, e_z_off, e_recess,
                    m_scale, m_z_off, m_curve, m_width, m_recess);
    }
}

rotate([0, 0, 180])
scale((width / (radius * 2)))
slime(radius, squish, face_size, face_z_frac,
      eye_scale, eye_spacing_scale, eye_z_offset, eye_recess,
      mouth_scale, mouth_z_offset, mouth_curve, mouth_width, mouth_recess,
      crown_type, crown_width, crown_drop, crown_band_h,
      crown_spike_h, crown_front_spike_h, crown_spikes, crown_wall);
