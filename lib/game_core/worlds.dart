import 'dart:math' as math;

/// The worlds a round travels through, in this order: each one is a stretch
/// of road that ends at a portal into the next, and after the last the
/// climb goes on at home. [home] is Pixel Lands, where every round starts;
/// each of the others changes the rules of the game.
enum WorldId {
  home,

  /// Ice Peak: the ice is slippery, so a ball that lands slides on much
  /// further and may slide off the edge; a ball that stands too long
  /// freezes and jumps weakly.
  ice(scoreMultiplier: 2, slides: true, freezes: true),

  /// The Moon: low gravity gives slow, floaty arcs that reach a little
  /// further for the same drag, and the meteorites float about.
  moon(scoreMultiplier: 2, gravityScale: 0.4, reachScale: 1.15, drifts: true),

  /// The Ember Lands: lava rises from below and catches a ball that waits
  /// too long, so the climb has to keep going.
  fire(scoreMultiplier: 3, risingLava: true),

  /// The Wizard Stadium: a field of a flying broom sport on a summer day,
  /// played with the phone on its side. The whole pitch is on the screen,
  /// brooms hover over it for the ball to hop on, and wizards on brooms fly
  /// after the ball: it has to hold out until the time is up, and then the
  /// portal onwards opens.
  stadium(scoreMultiplier: 3, flies: true, chases: true, wide: true);

  const WorldId({
    this.scoreMultiplier = 1,
    this.gravityScale = 1,
    this.reachScale = 1,
    this.slides = false,
    this.risingLava = false,
    this.freezes = false,
    this.drifts = false,
    this.flies = false,
    this.chases = false,
    this.wide = false,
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

  /// Whether a ball that stands still freezes and jumps weaker.
  final bool freezes;

  /// Whether the islands float slowly up and down and from side to side.
  final bool drifts;

  /// Whether the islands are brooms that hover and fly from side to side.
  final bool flies;

  /// Whether wizards chase the ball: instead of a road that ends at a
  /// portal, the ball has to hold out until the chase is over.
  final bool chases;

  /// Whether it is one wide screen, played with the phone on its side,
  /// instead of a climb.
  final bool wide;

  /// Whether the islands move at all.
  bool get moves => drifts || flies;

  bool get isHome => this == WorldId.home;

  /// The world the portal at the end of this one leads to.
  WorldId get next => values[(index + 1) % values.length];

  /// Launch speed of the same drag relative to home. The square root of
  /// gravity times reach keeps the shape of every arc and stretches it by
  /// [reachScale]; the flight itself is slower when gravity is low.
  double get speedScale => math.sqrt(gravityScale * reachScale);
}
