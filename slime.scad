// Water balloon / slime ball resting on a surface under its own weight.
// The top stays spherical; the bottom sags, flattens against the surface,
// and the sides bulge outward where the weight displaces volume downward.

radius = 20;        // original sphere radius
squish = 8;        // mm of height lost to gravity sag (try 1–10)

/* ---- internals ---- */

n = 300;

// Target height after squish, and scale factors for volume conservation.
// Solid-of-revolution volume scales as sr² · sz, so sr = 1/√sz.
target_h = 2 * radius - squish;
sz = target_h / (2 * radius);      // vertical scale   (< 1)
sr = 1 / sqrt(sz);                  // horizontal scale (> 1)

// Step 1 — build the sagging sphere profile (same shape as before,
//          but without the swell — the global sr handles that).
// Original sphere centered so its bottom touches z = 0:
//   x(θ) = R sin θ,  z(θ) = R (1 + cos θ)
// θ = 0 → apex (0, 2R);  θ = 180 → nadir (0, 0)

// Vertical deformation pulls points downward, more toward the bottom.
// Then the whole profile is compressed vertically by sz and expanded
// horizontally by sr to hit the target height while preserving volume.

sag_strength = squish / radius * 0.8;   // less sag → smaller contact patch

profile_pts = [for (i = [0:n])
    let(
        theta = 180 * i / n,

        // original sphere point
        x0 = radius * sin(theta),
        z0 = radius * (1 + cos(theta)),

        // asymmetric sag: 0 at top, full at bottom
        blend = pow((1 - cos(theta)) / 2, 1.5),
        z_sagged = z0 - (2 * radius * sag_strength) * blend,

        // horizontal swell: bulge peaks in the lower third,
        // creating a visible widening above the contact patch
        t = (1 - cos(theta)) / 2,               // 0 at top, 1 at bottom
        bulge = sin(pow(t, 3) * 180) * (squish / radius) * 0.6,
        x_swelled = x0 * (1 + bulge),

        // clamp at ground, then apply global rescale
        z_final = max(z_sagged, 0) * sz,
        x_final = x_swelled * sr
    )
    [x_final, z_final]
];

profile = concat(profile_pts, [[0, 0]]);

rotate_extrude($fn = 180)
    polygon(profile);
