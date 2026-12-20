import 'game_session.dart' show Vec2;

/// The walkable top of the hill in `assets/worlds/home_ground.webp`, traced
/// from the owner's Gemini picture: x across the 10 u court, y up from the
/// picture's bottom. The ball lands on this line from above only, so the cave
/// and the overhang never trap it.
const pixelLandsGround = <Vec2>[
  Vec2(0, 6.17),
  Vec2(4.23, 6.17),
  Vec2(4.44, 6.03),
  Vec2(4.87, 5.92),
  Vec2(5.29, 5.72),
  Vec2(5.71, 5.44),
  Vec2(6.14, 5.10),
  Vec2(6.35, 5.02),
  Vec2(6.45, 4.95),
  Vec2(6.50, 2.80),
  Vec2(6.77, 2.88),
  Vec2(7.20, 3.06),
  Vec2(7.62, 3.25),
  Vec2(10, 3.23),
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
