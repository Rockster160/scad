// Water balloon / slime ball resting on a surface under its own weight.
// The top stays spherical; the bottom sags, flattens against the surface,
// and the sides bulge outward where the weight displaces volume downward.

/* ============ PARAMETERS ============ */

width = 10;

radius = 20;        // original sphere radius
squish = 8;         // mm of height lost to gravity sag (try 1–10)

// Face parameters
face_size    = 1.0;  // scale all face features uniformly
face_z_frac  = 0.52; // vertical position of face center (0=bottom, 1=top)
recess       = 1.0;  // depth of face features carved into surface (mm)

// Eye overrides (multiplied with face_size)
eye_scale    = 2.0;  // scale eye radius
eye_spacing_scale = 2.0; // scale distance between eyes
eye_z_offset = 0;    // mm to shift eyes up(+) or down(-) from face center
eye_recess   = 1.0; // eye-specific recess depth (mm)

// Mouth overrides (multiplied with face_size)
mouth_scale  = 1.0;  // scale mouth overall size
mouth_z_offset = 0;  // mm to shift mouth up(+) or down(-) from default
mouth_curve  = 1.0;  // smile curvature: >0 = smile, <0 = frown, 0 = flat
mouth_width  = 35;   // arc half-angle in degrees (wider = longer mouth)
mouth_recess = 1.0; // mouth-specific recess depth (mm)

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

/* ============ ASSEMBLED SLIME ============ */

module slime(r=20, sq=8, size=1, z_frac=0.52,
             e_scale=1, e_spacing=1, e_z_off=0, e_recess=1,
             m_scale=1, m_z_off=0, m_curve=1, m_width=35, m_recess=1) {
    difference() {
        slime_body(r, sq);
        slime_face(r, sq, size, z_frac,
                    e_scale, e_spacing, e_z_off, e_recess,
                    m_scale, m_z_off, m_curve, m_width, m_recess);
    }
}

rotate([0, 0, 180])
scale((width / (radius * 2)))
slime(radius, squish, face_size, face_z_frac,
      eye_scale, eye_spacing_scale, eye_z_offset, eye_recess,
      mouth_scale, mouth_z_offset, mouth_curve, mouth_width, mouth_recess);
