import 'dart:math' as math;

import 'game_session.dart' show Vec2;

/// Where the ground of a world meets itself after going all the way round.
const groundSeam = -2.0;

/// The walkable top of the hill in `assets/worlds/home_ground.webp`: the
/// bright top edge of its grass, traced from the owner's Gemini picture (x
/// across the 10 u court, y up from the picture's bottom). A mound on the
/// left, a flat, a slope down to the cliff over the cave, and low ground on
/// the right.
const pixelLandsGround = <Vec2>[
  Vec2(groundSeam, 6.05),
  Vec2(0, 6.05),
  Vec2(1.22, 6.05),
  Vec2(1.32, 6.18),
  Vec2(1.45, 6.22),
  Vec2(1.50, 6.33),
  Vec2(2.65, 6.33),
  Vec2(2.72, 6.22),
  Vec2(2.85, 6.19),
  Vec2(2.92, 6.09),
  Vec2(3.00, 6.05),
  Vec2(4.70, 6.05),
  Vec2(4.75, 5.93),
  Vec2(4.95, 5.85),
  Vec2(5.05, 5.78),
  Vec2(5.25, 5.76),
  Vec2(5.60, 5.48),
  Vec2(5.85, 5.48),
  Vec2(5.95, 5.34),
  Vec2(6.20, 5.16),
  Vec2(6.35, 5.18),
  Vec2(6.45, 5.00),
  Vec2(6.55, 4.94),
  Vec2(6.70, 4.92),
  Vec2(6.73, 2.82),
  Vec2(6.80, 2.93),
  Vec2(7.10, 2.93),
  Vec2(7.20, 3.05),
  Vec2(7.28, 3.09),
  Vec2(7.38, 3.20),
  Vec2(10, 3.20),
  ..._pixelLandsMeadow,
];

/// The rest of the way round Pixel Lands, beyond the owner's picture: a
/// meadow with a mound, a dip, and the long back of the hill.
const _pixelLandsMeadow = <Vec2>[
  Vec2(12.0, 3.20),
  Vec2(12.8, 3.42),
  Vec2(13.8, 3.62),
  Vec2(15.4, 3.62),
  Vec2(16.4, 3.40),
  Vec2(17.4, 3.10),
  Vec2(18.6, 2.96),
  Vec2(20.6, 2.96),
  Vec2(21.8, 3.10),
  Vec2(23.0, 3.40),
  Vec2(24.2, 3.80),
  Vec2(25.6, 4.05),
  Vec2(27.6, 4.05),
  Vec2(29.0, 4.30),
  Vec2(30.6, 4.75),
  Vec2(32.2, 5.20),
  Vec2(33.8, 5.60),
  Vec2(35.4, 5.90),
  Vec2(36.6, 6.05),
  Vec2(38, 6.05),
];

/// Where a round starts in the other worlds: a low mound on the left, a flat
/// under the ball, and from there an easy slope down to the right that a
/// ball can lie on. No cave, so no cliff either.
const farGround = <Vec2>[
  Vec2(groundSeam, 6.05),
  Vec2(0, 6.05),
  Vec2(0.80, 6.08),
  Vec2(1.20, 6.17),
  Vec2(1.60, 6.27),
  Vec2(2.10, 6.31),
  Vec2(2.50, 6.27),
  Vec2(2.85, 6.14),
  Vec2(3.15, 6.05),
  Vec2(4.70, 6.05),
  Vec2(5.20, 6.00),
  Vec2(5.80, 5.88),
  Vec2(6.40, 5.73),
  Vec2(7.00, 5.59),
  Vec2(7.60, 5.50),
  Vec2(8.20, 5.47),
  Vec2(8.80, 5.51),
  Vec2(9.40, 5.60),
  Vec2(10, 5.66),
  Vec2(11.2, 5.86),
  Vec2(12.6, 5.95),
  Vec2(14.2, 5.84),
  Vec2(16.0, 5.55),
  Vec2(17.8, 5.38),
  Vec2(19.6, 5.45),
  Vec2(21.4, 5.70),
  Vec2(23.0, 5.98),
  Vec2(24.6, 6.10),
  Vec2(26.2, 6.02),
  Vec2(28.0, 5.76),
  Vec2(29.8, 5.52),
  Vec2(31.6, 5.46),
  Vec2(33.4, 5.60),
  Vec2(35.0, 5.82),
  Vec2(36.6, 5.98),
  Vec2(38, 6.05),
];

/// The floor of the cave under the hill, from its back wall out to the low
/// ground on the right, traced from the same picture.
const pixelLandsCave = <Vec2>[
  Vec2(groundSeam, 3.5),
  Vec2(0, 3.5),
  Vec2(0.54, 3.5),
  Vec2(0.55, 2.64),
  Vec2(0.92, 2.62),
  Vec2(1.08, 2.42),
  Vec2(1.20, 2.335),
  Vec2(5.94, 2.335),
  Vec2(6.02, 2.45),
  Vec2(6.12, 2.60),
  Vec2(6.28, 2.64),
  Vec2(6.58, 2.81),
  Vec2(6.72, 2.81),
  Vec2(6.80, 2.93),
  Vec2(7.10, 2.93),
  Vec2(7.20, 3.05),
  Vec2(7.28, 3.09),
  Vec2(7.38, 3.20),
  Vec2(10, 3.20),
  ..._pixelLandsMeadow,
];

/// The roof of the cave, from its back wall to the tip of the overhang. The
/// vines, roots and lanterns that hang from it are only painted.
const pixelLandsRoof = <Vec2>[
  Vec2(0.55, 2.64),
  Vec2(0.55, 3.5),
  Vec2(0.90, 3.85),
  Vec2(1.20, 4.15),
  Vec2(1.75, 4.15),
  Vec2(2.20, 4.60),
  Vec2(2.40, 4.73),
  Vec2(3.00, 4.73),
  Vec2(3.00, 4.46),
  Vec2(4.10, 4.46),
  Vec2(4.10, 4.72),
  Vec2(4.42, 4.72),
  Vec2(4.60, 4.95),
  Vec2(4.75, 5.02),
  Vec2(5.35, 5.02),
  Vec2(5.50, 4.78),
  Vec2(5.90, 4.72),
  Vec2(6.02, 4.46),
  Vec2(6.42, 4.46),
  Vec2(6.45, 4.70),
  Vec2(6.70, 4.70),
  Vec2(6.70, 4.92),
];

/// A ball whose centre is lower than this is in the cave or on the low
/// ground, a higher one over the hill: no ball resting on the hill is lower,
/// and none on the low ground is higher.
const pixelLandsLedge = 4.85;

/// The point of the line through [points] nearest to [p].
Vec2 nearestOnLine(List<Vec2> points, Vec2 p) {
  var best = points.first;
  var least = double.infinity;
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final along = points[i] - a;
    final length = along.dot(along);
    final t = length == 0 ? 0.0 : ((p - a).dot(along) / length).clamp(0.0, 1.0);
    final at = a + along * t;
    final away = p - at;
    final distance = away.dot(away);
    if (distance < least) {
      least = distance;
      best = at;
    }
  }
  return best;
}

/// Height of a piecewise linear [profile] at [x]; flat past both ends.
double groundHeight(List<Vec2> profile, double x) {
  if (profile.isEmpty) return double.negativeInfinity;
  if (x <= profile.first.x) return profile.first.y;
  for (var i = 1; i < profile.length; i++) {
    final b = profile[i];
    if (x <= b.x) {
      final a = profile[i - 1];
      final span = b.x - a.x;
      if (span <= 0) return b.y;
      return a.y + (b.y - a.y) * (x - a.x) / span;
    }
  }
  return profile.last.y;
}

/// Height of the centre of a ball of radius [r] resting on [profile] at
/// [x]. The ball sits on the highest point under it, so it bridges dips
/// narrower than itself and rolls round corners instead of sinking in.
/// Points that would hold it above [ceiling] are left out: a ball falling
/// beside a cliff lands at its foot, not on its top.
double groundRest(
  List<Vec2> profile,
  double x,
  double r, {
  double ceiling = double.infinity,
}) {
  if (profile.isEmpty) return double.negativeInfinity;
  var best = double.negativeInfinity;
  void hold(double height) {
    if (height <= ceiling && height > best) best = height;
  }

  double lift(double dx) => math.sqrt(math.max(0, r * r - dx * dx));
  const samples = 16;
  for (var i = 0; i <= samples; i++) {
    final p = x - r + 2 * r * i / samples;
    hold(groundHeight(profile, p) + lift(p - x));
  }
  for (final corner in profile) {
    final dx = corner.x - x;
    if (dx.abs() < r) hold(corner.y + lift(dx));
  }
  return best;
}
