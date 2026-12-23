import 'dart:math' as math;

import 'game_session.dart' show Vec2;

/// The walkable top of the hill in `assets/worlds/home_ground.webp`: the
/// bright top edge of its grass, traced from the owner's Gemini picture (x
/// across the 10 u court, y up from the picture's bottom). A mound on the
/// left, a flat, a slope down to the cliff over the cave, and low ground on
/// the right. In the other worlds the same hill has no cave.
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
  Vec2(6.70, 4.92),
  Vec2(6.73, 2.82),
  Vec2(6.80, 2.93),
  Vec2(7.10, 2.93),
  Vec2(7.20, 3.05),
  Vec2(7.28, 3.09),
  Vec2(7.38, 3.20),
  Vec2(10, 3.20),
];

/// The floor of the cave under the hill, from its back wall out to the low
/// ground on the right, traced from the same picture.
const pixelLandsCave = <Vec2>[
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

/// Height of the centre of a ball of radius [r] resting on an open [line]
/// at [x], round its ends too; minus infinity past them, where nothing holds
/// it up.
double lineRest(List<Vec2> line, double x, double r) {
  var best = double.negativeInfinity;
  void hold(double at, double height) {
    final dx = at - x;
    if (dx.abs() >= r) return;
    best = math.max(best, height + math.sqrt(r * r - dx * dx));
  }

  const samples = 16;
  for (var i = 0; i <= samples; i++) {
    final p = x - r + 2 * r * i / samples;
    if (p < line.first.x || p > line.last.x) continue;
    hold(p, groundHeight(line, p));
  }
  for (final corner in line) {
    hold(corner.x, corner.y);
  }
  return best;
}
