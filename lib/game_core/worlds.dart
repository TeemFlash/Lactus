import 'dart:math' as math;

/// What is different about playing in a dimension. Each [WorldId] has its
/// own set; a round of chaos puts the rules of one under the sky of another.
class WorldRules {
  const WorldRules({
    this.scoreMultiplier = 1,
    this.gravityScale = 1,
    this.reachScale = 1,
    this.gapScale = 1,
    this.slides = false,
    this.risingLava = false,
    this.freezes = false,
    this.drifts = false,
    this.springs = false,
    this.windy = false,
    this.swims = false,
    this.turns = false,
    this.mirrors = false,
    this.dark = false,
    this.sweeps = false,
    this.lifts = false,
    this.sinks = false,
    this.burns = false,
    this.heels = false,
    this.watched = false,
    this.sticks = false,
    this.wishes = false,
    this.dice = false,
    this.hunted = false,
    this.belts = false,
  });

  /// Landings away from home are worth more.
  final int scoreMultiplier;

  /// Gravity relative to home.
  final double gravityScale;

  /// How much further and higher the same drag throws than at home.
  final double reachScale;

  /// How far apart the islands are, on top of [reachScale].
  final double gapScale;

  /// Whether the ground is ice: a landing ball keeps more of its speed and
  /// friction hardly slows it.
  final bool slides;

  /// Whether lava rises from the bottom of the screen.
  final bool risingLava;

  /// Whether a ball that stands still freezes and jumps weaker.
  final bool freezes;

  /// Whether the islands float slowly up and down and from side to side.
  final bool drifts;

  /// Whether the ground is springy: a ball that comes down hard hops, and
  /// may be thrown again out of the hop.
  final bool springs;

  /// Whether a wind blows, now to one side and now to the other.
  final bool windy;

  /// Whether it is under water: the water slows the ball down, and one more
  /// stroke may be made on the way.
  final bool swims;

  /// Whether the rows of islands go round, neighbours the opposite way, and
  /// hold nearly still for as long as the player aims.
  final bool turns;

  /// Whether left and right are swapped: the ball flies to the side it was
  /// pulled to.
  final bool mirrors;

  /// Whether it is dark but for the light the ball carries.
  final bool dark;

  /// Whether the islands glide from side to side, and hold nearly still for
  /// as long as the player aims.
  final bool sweeps;

  /// Whether the islands go up and down like lifts, neighbours the opposite
  /// way, and hold nearly still for as long as the player aims.
  final bool lifts;

  /// Whether an island sinks under the ball, and at last falls apart.
  final bool sinks;

  /// Whether an island catches fire under the ball and burns away.
  final bool burns;

  /// Whether the islands are decks that heel over, now to one side and now
  /// to the other, so that a resting ball rolls away; they hold nearly still
  /// for as long as the player aims.
  final bool heels;

  /// Whether a beam from a tower goes round: an island it finds a resting
  /// ball on falls apart.
  final bool watched;

  /// Whether the ground is deep snow, where a ball stays where it lands.
  final bool sticks;

  /// Whether every throw may be followed by a second one in mid-air.
  final bool wishes;

  /// Whether dice bring a new rule every few islands: see [DiceRule].
  final bool dice;

  /// Whether wizards on brooms hunt the ball: see `Hunt`.
  final bool hunted;

  /// Whether the top of an island is a running belt, which carries a resting
  /// ball off over its edge, neighbours the opposite way; it nearly stops for
  /// as long as the player aims.
  final bool belts;

  /// Whether the islands are ever anywhere but where they were made.
  bool get moves => drifts || sweeps || lifts || sinks || turns || heels;

  /// Launch speed of the same drag relative to home. The square root of
  /// gravity times reach keeps the shape of every arc and stretches it by
  /// [reachScale]; the flight itself is slower when gravity is low.
  double get speedScale => math.sqrt(gravityScale * reachScale);

  WorldRules withLava() => WorldRules(
    scoreMultiplier: scoreMultiplier,
    gravityScale: gravityScale,
    reachScale: reachScale,
    gapScale: gapScale,
    slides: slides,
    risingLava: true,
    freezes: freezes,
    drifts: drifts,
    springs: springs,
    windy: windy,
    swims: swims,
    turns: turns,
    mirrors: mirrors,
    dark: dark,
    sweeps: sweeps,
    lifts: lifts,
    sinks: sinks,
    burns: burns,
    heels: heels,
    watched: watched,
    sticks: sticks,
    wishes: wishes,
    dice: dice,
    hunted: hunted,
    belts: belts,
  );
}

/// The dimensions a round travels through: each one is a stretch of road
/// that ends at a portal into another, picked at random. [home] is Pixel
/// Lands, where the game starts; each of the others changes its rules.
enum WorldId {
  home(WorldRules()),

  /// Ice Peak: the ice is slippery, so a ball that lands slides on much
  /// further and may slide off the edge; a ball that stands too long
  /// freezes and jumps weakly.
  ice(WorldRules(scoreMultiplier: 2, slides: true, freezes: true)),

  /// The Moon: low gravity gives slow, floaty arcs that reach a little
  /// further for the same drag, and the islands float about.
  moon(
    WorldRules(
      scoreMultiplier: 2,
      gravityScale: 0.4,
      reachScale: 1.15,
      drifts: true,
    ),
  ),

  /// The Ember Lands: lava rises from below and catches a ball that waits
  /// too long, so the climb has to keep going.
  fire(WorldRules(scoreMultiplier: 3, risingLava: true)),

  /// The Wizard Stadium: islands over the pitch and round the stands of the
  /// owner's picture, where wizards on brooms hunt the ball. [GameMode.match]
  /// is played there too, seven a side.
  stadium(WorldRules(scoreMultiplier: 3, hunted: true)),

  /// Olympus: the islands rest on cloud, which throws the ball up again.
  olympus(WorldRules(scoreMultiplier: 2, springs: true)),

  /// Asgard: the climb goes up the world tree from [Realm] to [Realm]. In
  /// the city at the top a wind blows, to and fro.
  asgard(WorldRules(scoreMultiplier: 2, windy: true)),

  /// Atlantis, at the bottom of the sea: slow, with a second stroke.
  atlantis(
    WorldRules(
      scoreMultiplier: 2,
      gravityScale: 0.5,
      reachScale: 1.05,
      gapScale: 0.9,
      swims: true,
    ),
  ),

  /// The Underworld: dark but for the ball's own light.
  underworld(WorldRules(scoreMultiplier: 3, dark: true)),

  /// The Sands of Ra: everything is heavy, and the sand gives way.
  sands(
    WorldRules(
      scoreMultiplier: 3,
      gravityScale: 1.5,
      reachScale: 0.85,
      sinks: true,
    ),
  ),

  /// The sky of Tengri over the endless steppe, which has no walls.
  tengri(WorldRules(scoreMultiplier: 2, turns: true)),

  /// The Land of Spirits, seen in a mirror: left is right.
  spirits(WorldRules(scoreMultiplier: 2, mirrors: true)),

  /// The City of the Sun: its stones glide like the hands of a clock, and
  /// time holds its breath while the player aims.
  sun(WorldRules(scoreMultiplier: 2, sweeps: true)),

  /// The Long Road, in the spirit of the great tales of a ring: from the
  /// green hills to the mountain of fire, [Realm] by [Realm].
  road(WorldRules(scoreMultiplier: 3, watched: true)),

  /// The Corsair Sea, in the spirit of pirate films: the islands are decks,
  /// and the swell heels them over.
  corsairs(WorldRules(scoreMultiplier: 2, heels: true)),

  /// The Winter behind the Door, in the spirit of tales of a wardrobe that
  /// leads into the snow: deep snow holds the ball, and the frost sets in.
  winter(WorldRules(scoreMultiplier: 2, sticks: true, freezes: true)),

  /// The Jungle Game, in the spirit of tales of a board game that comes
  /// alive: every few islands the dice bring another rule.
  jungle(WorldRules(scoreMultiplier: 3, dice: true)),

  /// The City of the Lamp, after the tale of Aladdin: the lamp grants every
  /// throw a second one in mid-air.
  lamp(WorldRules(scoreMultiplier: 2, wishes: true)),

  /// The World of Fitness, all aerobics of the eighties: five places from
  /// the Iron Hall to the Champions' Wall, [Realm] by [Realm].
  fitness(WorldRules(scoreMultiplier: 2, belts: true));

  const WorldId(this.rules);

  /// How it is played.
  final WorldRules rules;

  int get scoreMultiplier => rules.scoreMultiplier;
  double get gravityScale => rules.gravityScale;
  double get reachScale => rules.reachScale;
  double get speedScale => rules.speedScale;
  bool get slides => rules.slides;
  bool get risingLava => rules.risingLava;
  bool get freezes => rules.freezes;
  bool get drifts => rules.drifts;

  bool get isHome => this == WorldId.home;

  /// The worlds of myth and of tales.
  bool get isMyth => index >= WorldId.olympus.index;
}

/// The lands that the road through a world leads to one after another, each
/// with a rule and a look of its own: the worlds on the world tree of Asgard
/// from the roots up, those along the Long Road and the places of the World of
/// Fitness.
enum Realm {
  /// Under the roots, where the dead go: dark but for the ball's own light.
  helheim(WorldRules(scoreMultiplier: 2, dark: true)),

  /// Ice and mist: whatever lands slides on.
  niflheim(WorldRules(scoreMultiplier: 2, slides: true)),

  /// Fire: an island burns away under the ball.
  muspelheim(WorldRules(scoreMultiplier: 3, burns: true)),

  /// The halls of the dwarves: the islands go up and down like their lifts.
  svartalfheim(WorldRules(scoreMultiplier: 3, gapScale: 0.9, lifts: true)),

  /// The land of the giants: everything is far apart, and a throw takes the
  /// ball as far as a giant steps.
  jotunheim(WorldRules(scoreMultiplier: 2, reachScale: 1.35)),

  /// The world of people. The serpent that lies round it bites its own tail,
  /// so what flies out on one side comes back in on the other.
  midgard(WorldRules(scoreMultiplier: 2, turns: true)),

  /// The gardens of the Vanir: the turf is so deep that it throws the ball up
  /// again.
  vanaheim(WorldRules(scoreMultiplier: 2, springs: true)),

  /// The bright home of the elves, where the ball weighs next to nothing.
  alfheim(WorldRules(scoreMultiplier: 2, gravityScale: 0.35, reachScale: 1.1)),

  /// The golden city of the gods, where the wind blows.
  asgard(WorldRules(scoreMultiplier: 3, windy: true)),

  /// Green hills with round doors, where the Long Road sets out: nothing
  /// there is out of the ordinary.
  hills(WorldRules(scoreMultiplier: 2), WorldId.road),

  /// The old wood, whose trees walk from side to side.
  oldwood(WorldRules(scoreMultiplier: 2, sweeps: true), WorldId.road),

  /// The valley of waterfalls, where everything is light.
  falls(
    WorldRules(scoreMultiplier: 2, gravityScale: 0.45, reachScale: 1.1),
    WorldId.road,
  ),

  /// The halls under the mountain: dark but for the ball's own light.
  halls(WorldRules(scoreMultiplier: 3, dark: true), WorldId.road),

  /// The golden wood, whose leaves throw the ball up again.
  goldwood(WorldRules(scoreMultiplier: 2, springs: true), WorldId.road),

  /// The plains of the riders, where the wind blows.
  plains(WorldRules(scoreMultiplier: 2, windy: true), WorldId.road),

  /// The white city, whose terraces go up and down.
  whitecity(
    WorldRules(scoreMultiplier: 3, gapScale: 0.9, lifts: true),
    WorldId.road,
  ),

  /// The black land under the eye of the tower.
  blackland(WorldRules(scoreMultiplier: 3, watched: true), WorldId.road),

  /// The mountain of fire at the end of the road: islands burn away.
  doom(WorldRules(scoreMultiplier: 4, burns: true), WorldId.road),

  /// The Iron Hall, where the ball weighs as much as the iron about it.
  gym(
    WorldRules(scoreMultiplier: 2, gravityScale: 1.4, reachScale: 0.9),
    WorldId.fitness,
  ),

  /// The Running Track, whose islands are treadmills.
  track(WorldRules(scoreMultiplier: 2, belts: true), WorldId.fitness),

  /// The Trampoline Park.
  bounce(WorldRules(scoreMultiplier: 2, springs: true), WorldId.fitness),

  /// The Great Pool, under water.
  pool(
    WorldRules(
      scoreMultiplier: 2,
      gravityScale: 0.5,
      reachScale: 1.05,
      gapScale: 0.9,
      swims: true,
    ),
    WorldId.fitness,
  ),

  /// The Champions' Wall: its islands go up and down on ropes.
  summit(
    WorldRules(scoreMultiplier: 3, gapScale: 0.9, lifts: true),
    WorldId.fitness,
  );

  const Realm(this.rules, [this.world = WorldId.asgard]);

  /// The world whose road it is on.
  final WorldId world;

  /// Those of [world], in the order of its road; empty if it has none.
  static List<Realm> of(WorldId world) => _of[world] ?? const [];
  static final _of = {
    for (final world in WorldId.values)
      world: [
        for (final realm in values)
          if (realm.world == world) realm,
      ],
  };

  /// The one the road goes on to from here; null at its end.
  Realm? get next =>
      index + 1 < values.length && values[index + 1].world == world
      ? values[index + 1]
      : null;

  /// How it is played.
  final WorldRules rules;
}

/// What the dice of [WorldId.jungle] may bring.
enum DiceRule {
  wind(WorldRules(scoreMultiplier: 3, dice: true, windy: true)),
  springs(WorldRules(scoreMultiplier: 3, dice: true, springs: true)),
  mirror(WorldRules(scoreMultiplier: 3, dice: true, mirrors: true)),
  night(WorldRules(scoreMultiplier: 3, dice: true, dark: true)),
  walk(WorldRules(scoreMultiplier: 3, dice: true, sweeps: true)),
  slide(WorldRules(scoreMultiplier: 3, dice: true, slides: true));

  const DiceRule(this.rules);

  final WorldRules rules;
}
