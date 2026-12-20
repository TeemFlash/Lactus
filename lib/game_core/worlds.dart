import 'dart:math' as math;

/// The worlds a round can travel through. [home] is Pixel Lands, where every
/// round starts; the others are reached only through a portal, and each one
/// changes one rule of the game.
enum WorldId {
  home,

  /// Ice Peak: the ice is slippery, so a ball that lands slides on much
  /// further and may slide off the edge.
  ice(scoreMultiplier: 2, slides: true),

  /// The Moon: low gravity gives slow, floaty arcs that reach a little
  /// further for the same drag.
  moon(scoreMultiplier: 2, gravityScale: 0.4, reachScale: 1.15),

  /// The Ember Lands: lava rises from below and catches a ball that waits
  /// too long, so the climb has to keep going.
  fire(scoreMultiplier: 3, risingLava: true);

  const WorldId({
    this.scoreMultiplier = 1,
    this.gravityScale = 1,
    this.reachScale = 1,
    this.slides = false,
    this.risingLava = false,
  });

  /// Landings away from home are worth more.
  final int scoreMultiplier;

  /// Gravity relative to home.
  final double gravityScale;

  /// How much further and higher the same drag throws than at home.
  final double reachScale;

  /// Whether the ground is ice: a landing ball keeps more of its speed and
  /// friction hardly slows it.
  final bool slides;

  /// Whether lava rises from the bottom of the screen.
  final bool risingLava;

  bool get isHome => this == WorldId.home;

  /// Launch speed of the same drag relative to home. The square root of
  /// gravity times reach keeps the shape of every arc and stretches it by
  /// [reachScale]; the flight itself is slower when gravity is low.
  double get speedScale => math.sqrt(gravityScale * reachScale);
}
