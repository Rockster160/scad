// Water balloon / slime ball resting on a surface under its own weight.
// The top stays spherical; the bottom sags, flattens against the surface,
// and the sides bulge outward where the weight displaces volume downward.

/* ============ GLOBAL DEFAULTS ============ */
// These apply to all slimes unless overridden per-instance.

// Body
g_radius = 20;       // internal sphere radius (used for profile math)
g_squish = 8;        // mm of height lost to gravity sag (1–10)

// Face — shared across all slimes
g_face_size    = 1.0;
g_face_z       = 0.52;  // vertical position (0=bottom, 1=top)
g_eye_scale    = 1.5;
g_eye_spacing  = 1.5;
g_eye_z_offset = 3;
g_eye_recess   = 1.0;
g_mouth_scale  = 1.0;
g_mouth_z_offset = 0;
g_mouth_curve  = 0.5;   // >0 smile, <0 frown, 0 flat
g_mouth_width  = 45;    // arc half-angle (degrees)
g_mouth_recess = 1.6;

// Crown defaults
g_crown_width   = 10;   // crown diameter (mm)
g_crown_drop    = 1;    // mm from top of slime to bottom of band
g_crown_band_h  = 5;
g_crown_spike_h = 3;
g_crown_front_spike_h = 4;  // queen only
g_crown_spikes  = 5;
g_crown_wall    = 1.2;

/* ============ SLIME BODY ============ */

module slime_body(r, sq) {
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

function _slime_surface_r(r, sq, z_frac) =
  let(
    target_h = 2 * r - sq,
    sz = target_h / (2 * r),
    sr = 1 / sqrt(sz),
    z_abs = z_frac * target_h,
    z_sphere = z_abs / sz,
    cos_theta = (z_sphere / r) - 1,
    sin_theta = sqrt(max(0, 1 - cos_theta * cos_theta)),
    x0 = r * sin_theta,
    t = (1 - cos_theta) / 2,
    bulge = sin(pow(t, 3) * 180) * (sq / r) * 0.6
  )
  x0 * (1 + bulge) * sr;

module slime_face(r, sq, size, z_frac,
           e_scale, e_spacing, e_z_off, e_recess,
           m_scale, m_z_off, m_curve, m_width, m_recess) {
  h = 2 * r - sq;
  face_z = h * z_frac;

  _eye_spacing = 5.5 * size * e_spacing;
  _eye_r       = 3.2 * size * e_scale;
  _eye_z       = face_z + e_z_off;
  _eye_surface = _slime_surface_r(r, sq, _eye_z / h);

  for (side = [-1, 1])
    translate([side * _eye_spacing, _eye_surface - _eye_r + e_recess, _eye_z])
      sphere(r = _eye_r, $fn = 64);

  _mouth_drop  = 5.5 * size * m_scale;
  _mouth_arc_r = 3.5 * size * m_scale;
  _mouth_thick = 0.7 * size * m_scale;
  _mouth_z     = face_z - _mouth_drop + m_z_off;
  _mouth_surface = _slime_surface_r(r, sq, _mouth_z / h);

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

module _crown(inner_r, wall, band_h, spike_heights, spikes) {
  outer_r = inner_r + wall;
  spike_angle = 360 / spikes;
  half = spike_angle / 2 * 0.85;
  arc_steps = 6;

  difference() {
    cylinder(r = outer_r, h = band_h, $fn = 72);
    translate([0, 0, -0.1])
      cylinder(r = inner_r, h = band_h + 0.2, $fn = 72);
  }

  for (i = [0:spikes-1]) {
    a = i * spike_angle;
    sh = spike_heights[i];
    intersection() {
      difference() {
        cylinder(r = outer_r + 0.1, h = band_h + sh + 1, $fn = 72);
        translate([0, 0, -0.1])
          cylinder(r = inner_r - 0.1, h = band_h + sh + 2, $fn = 72);
      }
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

module crown_king(r, sq, crown_r, drop, band_h, spike_h, spikes, wall) {
  h = 2 * r - sq;
  spike_heights = [for (i = [0:spikes-1]) spike_h];
  translate([0, 0, h - drop])
    _crown(crown_r, wall, band_h, spike_heights, spikes);
}

module crown_queen(r, sq, crown_r, drop, band_h, spike_h, front_spike_h, spikes, wall) {
  h = 2 * r - sq;
  spike_heights = [for (i = [0:spikes-1])
    (i == 0) ? front_spike_h : spike_h
  ];
  translate([0, 0, h - drop])
    rotate([0, 0, 90])
    _crown(crown_r, wall, band_h, spike_heights, spikes);
}

/* ============ PUBLIC MODULE ============ */

// Main slime module. Call once per slime instance.
// All params have sensible defaults from globals — override only what differs.
//
// Usage:
//   slime();                                    // default slime, no crown
//   slime(w=14.4, crown="king");                // 3x volume king
//   slime(w=18.2, crown="queen", c_drop=2);     // 6x volume queen
//   slime(w=10, face_z=0.45, mouth_curve=-1);   // small frowning slime

module slime(
  // Size (mm diameter)
  w = 20,

  // Face overrides
  face_size      = g_face_size,
  face_z         = g_face_z,
  eye_scale      = g_eye_scale,
  eye_spacing    = g_eye_spacing,
  eye_z_offset   = g_eye_z_offset,
  eye_recess     = g_eye_recess,
  mouth_scale    = g_mouth_scale,
  mouth_z_offset = g_mouth_z_offset,
  mouth_curve    = g_mouth_curve,
  mouth_width    = g_mouth_width,
  mouth_recess   = g_mouth_recess,

  // Crown — "none", "king", "queen"
  crown           = "none",
  c_width         = g_crown_width,
  c_drop          = g_crown_drop,
  c_band_h        = g_crown_band_h,
  c_spike_h       = g_crown_spike_h,
  c_front_spike_h = g_crown_spike_h,
  c_spikes        = g_crown_spikes,
  c_wall          = g_crown_wall
) {
  r  = g_radius;
  sq = g_squish;
  s  = w / (r * 2);
  c_r = c_width / 2;

  rotate([0, 0, 180])
  scale(s)
  difference() {
    union() {
      slime_body(r, sq);
      if (crown == "king")
        crown_king(r, sq, c_r, c_drop, c_band_h, c_spike_h,
               c_spikes, c_wall);
      if (crown == "queen")
        crown_queen(r, sq, c_r, c_drop, c_band_h, c_spike_h,
              c_front_spike_h, c_spikes, c_wall);
    }
    slime_face(r, sq, face_size, face_z,
          eye_scale, eye_spacing, eye_z_offset, eye_recess,
          mouth_scale, mouth_z_offset, mouth_curve,
          mouth_width, mouth_recess);
  }
}

/* ============ PRESETS ============ */

module slime_droplet() {
  slime(
    w = 10,
    eye_scale = 2.0, eye_spacing = 2.0, eye_z_offset = 2
  );
}

module slime_big() {
  slime(
    w = 14,
    eye_scale = 1.25, eye_spacing = 1.25, eye_z_offset = 2,
    mouth_curve = 0.3, mouth_width = 50
  );
}

module slime_queen() {
  slime(
    w = 16,
    mouth_curve = 0.2, mouth_width = 45,
    crown = "queen",
    c_width = 10, c_drop = 1, c_band_h = 5,
    c_spike_h = 3, c_front_spike_h = 4, c_spikes = 5
  );
}

module slime_king() {
  slime(
    w = 16,
    mouth_curve = 0.2, mouth_width = 45,
    crown = "king",
    c_width = 20, c_drop = 2, c_band_h = 2,
    c_spike_h = 4, c_spikes = 8
  );
}

/* ============ SCENE ============ */

slime_droplet();
// slime_big();
// slime_queen();
// slime_king();
