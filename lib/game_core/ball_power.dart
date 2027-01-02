/// What each ball can do that the others cannot. None of them gives points
/// of its own, so records stay comparable. Those with a [cooldown] must
/// recharge after each use, the strongest the longest; the others are always
/// on.
enum BallPower {
  /// A streak of perfect landings survives a slip.
  classic(20),

  /// Paints the islands it lands on; coming down on paint breaks no streak.
  graffiti,

  /// [lunarThrows] throws in a row are made as if on the Moon.
  galaxy(30),

  /// Bounces up off the lava. Islands that burn under a ball burn half as
  /// fast under this one.
  lava(30),

  /// Never freezes, and cracked islands hold twice as long under it.
  ice,

  /// Heavy: the wind hardly moves it, and it bounces harder off rock.
  chrome,

  /// Holds on to the edge of an island instead of rolling off.
  snake,

  /// Springs: a throw started within [springTime] of a landing is stronger,
  /// and no weaker for a ball that still rolls.
  airless,

  /// A fall is wound back to where the last throw was made.
  retro(60),

  /// Flaps its wings: one more throw in mid-air.
  golden(20);

  const BallPower([this.cooldown = 0]);

  /// Seconds in play until it can be used again; 0 for one always on.
  final double cooldown;

  /// The power of the ball design with this [id]; they share their names.
  static BallPower? of(String id) => values.asNameMap()[id];

  static const lunarThrows = 3;

  /// How high the lava throws it.
  static const lavaJump = 6.5;
  static const iceHold = 2.0;
  static const burnHold = 2.0;
  static const chromeWind = 0.25;
  static const chromeBounce = 0.78;
  static const springTime = 1.0;
  static const springThrow = 1.15;

  /// How long the ball is seen flying back.
  static const rewindTime = 0.7;
}
