import 'dart:math' as math;

/// The worlds a round travels through: each one is a stretch of road that
/// ends at a portal into another, picked at random. [home] is Pixel Lands,
/// where the game starts; each of the others changes its rules.
enum WorldId {
  home,

  /// Ice Peak: the ice is slippery, so a ball that lands slides on much
  /// further and may slide off the edge; a ball that stands too long
  /// freezes and jumps weakly.
  ice(scoreMultiplier: 2, slides: true, freezes: true),

  /// The Moon: low gravity gives slow, floaty arcs that reach a little
  /// further for the same drag, and the islands float about.
  moon(scoreMultiplier: 2, gravityScale: 0.4, reachScale: 1.15, drifts: true),

  /// The Ember Lands: lava rises from below and catches a ball that waits
  /// too long, so the climb has to keep going.
  fire(scoreMultiplier: 3, risingLava: true),

  /// The Wizard Stadium: two teams of wizards on brooms play a match
  /// over the pitch of the owner's picture, seven a side. It is one screen, lying on its
  /// side; the portal opens when the match is won.
  stadium(scoreMultiplier: 3, plays: true, wide: true);

  const WorldId({
    this.scoreMultiplier = 1,
    this.gravityScale = 1,
    this.reachScale = 1,
    this.slides = false,
    this.risingLava = false,
    this.freezes = false,
    this.drifts = false,
    this.plays = false,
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

  /// Whether a match is played there: instead of a road that ends at a
  /// portal, the match has to be won.
  final bool plays;

  /// Whether it is one wide screen, played with the phone on its side,
  /// instead of a climb.
  final bool wide;

  bool get isHome => this == WorldId.home;

  /// Launch speed of the same drag relative to home. The square root of
  /// gravity times reach keeps the shape of every arc and stretches it by
  /// [reachScale]; the flight itself is slower when gravity is low.
  double get speedScale => math.sqrt(gravityScale * reachScale);
}
