import 'dart:math' as math;

import 'game_session.dart' show Vec2;

/// The walkable top of the hill in `assets/worlds/home_ground.webp`: the
/// bright top edge of its grass, traced from the owner's Gemini picture (x
/// across the 10 u court, y up from the picture's bottom). A mound on the
/// left, a flat where the round starts, a slope down to the cliff over the
/// cave, and low ground on the right. The ball lands on this line from above
/// only, so the cave and the overhang never trap it.
const pixelLandsGround = <Vec2>[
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
  Vec2(6.58, 2.81),
  Vec2(6.72, 2.81),
  Vec2(6.80, 2.93),
  Vec2(7.10, 2.93),
  Vec2(7.20, 3.05),
  Vec2(7.28, 3.09),
  Vec2(7.38, 3.20),
  Vec2(10, 3.20),
];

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
