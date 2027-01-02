/// Gameplay values use world units (u) and seconds; this file stays pure Dart.
abstract final class GameConfig {
  static const worldWidth = 10.0;

  /// Every world but the Wizard Stadium goes round the player like the wall
  /// of a tower: [ringWidth] u along it and the ball is back where it was. The
  /// screen shows [worldWidth] of them.
  static const ringWidth = 40.0;

  /// Islands stand all the way round: each row of the road has one on every
  /// side, [ringWidth] / [ringSides] u apart, each up to [ringRise] higher or
  /// lower than the row.
  static const ringSides = 4;
  static const ringRise = 0.35;
  static const ballRadius = 0.40;
  static const gravity = 28.0;
  static const collisionEpsilon = 1e-9;
  static const fixedDt = 1 / 120;

  // Drag back and release: the ball flies the opposite way, like a sling.
  static const vMax = 22.0;
  static const maxDrag = 3.0;
  static const minDrag = 0.25;
  static const wallRestitution = 0.85;
  static const previewDots = 9;
  static const previewStep = 0.06;
  static const previewDotRadius = 0.075;
  static const previewOpacity = 0.7;
  static const landSlack = 0.5; // Fraction of the radius that may hang off.
  static const perfectZone = 0.33; // Central fraction of an island's half.
  static const perfectBonusMax = 3; // A perfect streak adds at most this.
  static const startX = 3.7;

  /// Where the ball starts in the cave of Pixel Lands.
  static const caveStartX = 4.75;

  // Floating islands. Difficulty ramps over [difficultyIslands] islands.
  static const islandHalfWidthMax = 1.45;
  static const islandHalfWidthMin = 0.9;
  static const islandGapEasyMin = 2.4;
  static const islandGapEasyMax = 3.4;
  static const islandGapHardMin = 3.2;
  static const islandGapHardMax = 4.6;
  static const islandShiftMin = 1.6;
  static const islandShiftMax = 6.0;
  static const islandEdgeMargin = 0.15;
  static const difficultyIslands = 40;
  static const islandPixelsPerUnit = 27;

  // Islands are solid: a ball that hits one from below or the side bounces
  // off, keeping [bodyRestitution] of its speed into the rock.
  static const bodyRestitution = 0.45;
  static const bodyFriction = 0.9;

  // What floats over the Moon has no level top: the ball comes down on the
  // very outline, hops, keeping [crownBounce] of its speed into it and
  // [crownFriction] of its speed along it, and settles once it hits softer
  // than [crownSettle] where the outline is no steeper than [crownSteep].
  // They grip a rolling ball [crownGrip] times as well as plain ground.
  static const crownBounce = 0.28;
  static const crownFriction = 0.45;
  static const crownSettle = 1.6;
  static const crownSteep = 1.3;
  static const crownGrip = 1.7;

  // Some islands are cracked ([crackedShareMin] of them at first, up to
  // [crackedShareMax]) and crumble [crumbleTime] s after the ball lands on
  // them. In the Ember Lands any island the lava comes within
  // [lavaCrumbleReach] of crumbles in [lavaCrumbleTime] s.
  static const crackedShareMin = 0.12;
  static const crackedShareMax = 0.3;
  static const crumbleTime = 2.2;

  /// How long an island of Muspelheim burns under the ball, in s.
  static const burnTime = 3.4;
  static const crumbleShake = 0.9;
  static const lavaCrumbleReach = 1.8;
  static const lavaCrumbleTime = 1.2;
  static const debrisTime = 1.6;

  // Ice Peak: a ball that stands still for [frostDelay] s starts to freeze;
  // [frostTime] s later its throw is down to [frostWeakest] of full speed.
  static const frostDelay = 2.5;
  static const frostTime = 7.0;
  static const frostWeakest = 0.35;

  // The Moon: islands float [driftX] u to each side and [driftY] u up
  // and down.
  static const driftX = 0.35;
  static const driftY = 0.22;

  /// The match in the Wizard Stadium is one screen, [arenaWidth] by [arenaHeight] like
  /// its picture, with the pitch at [arenaGround].
  static const arenaWidth = 160 / 9;
  static const arenaHeight = 10.0;
  static const arenaGround = 1.5;

  /// Nobody flies higher: the points of the match are shown there.
  static const arenaCeiling = 7.9;

  /// The ball there is as big as the ones in the picture.
  static const arenaBallRadius = 14 / 75.6;

  // The wizards who hunt the ball between the islands of the Wizard Stadium
  // (`Hunt`): how many, how they circle the ball, how long the ball is let be
  // at first, how long between two dives and how long the aim at first and
  // after [huntDives] of them, and the dive itself.
  static const hunters = 3;
  static const huntOrbit = 3.3;
  static const huntOrbitRate = 0.5;
  static const huntSpeed = 3.4;
  static const huntAccel = 10.0;
  static const huntFirst = 4.0;
  static const huntEveryStart = 5.0;
  static const huntEveryEnd = 3.5;
  static const huntAimStart = 1.7;
  static const huntAimEnd = 1.2;
  static const huntDives = 12;
  static const huntDive = 8.0;
  static const huntRunUp = 2.4;
  static const huntReach = 4.2;
  static const huntOvershoot = 1.8;
  static const huntDiveTime = 1.3;
  static const huntCatch = 0.65;

  /// A ball this far from the spot they dive at has got away.
  static const huntEscape = 1.2;

  /// The match in the Wizard Stadium (`SkyMatch`), seven a side. A goal
  /// is worth [goalPoints], the winged ball [wingedPoints]; catching it ends
  /// the match. The teams hang still for [matchWake] seconds at first, and
  /// play goes on [goalRest] seconds after a goal. For the round's score a
  /// goal counts as one landing and the winged ball as fifteen.
  static const goalPoints = 10;
  static const wingedPoints = 150;
  static const matchWake = 2.0;
  static const goalRest = 1.3;

  /// The red ball is light: it falls at [throwGravity], and a full drag
  /// throws it at [throwSpeed]. It goes through a ring within [ringReach] of
  /// its middle. Strikers catch it within [catchReach], wardens within
  /// [wardenReach]; they see a throw only after [strikerWits] seconds.
  static const throwGravity = 14.0;
  static const throwSpeed = 15.0;
  static const ringReach = 0.42;
  static const catchReach = 0.55;
  static const wardenReach = 0.55;
  static const strikerWits = 0.15;

  /// How far from each other the riders keep, as far as they can.
  static const flyerRoom = 1.6;
  static const flyerAccel = 11.0;
  static const strikerSpeed = 3.0;
  static const wardenWits = 0.18;
  static const wingedDodge = 0.8;
  static const wardenSpeed = 3.6;
  static const rivalHolderSpeed = 2.8;
  static const rivalShootFrom = 4.2;
  static const tackleLuck = 0.08;

  /// A striker of the other team near the one who has the ball winds up for
  /// [lungeAim] seconds and lunges at the spot it picked. A lunge that hits
  /// somebody who has thrown the ball already is a foul; the share
  /// [foulSeen] of them gives a free throw.
  static const lungeReach = 1.9;
  static const lungeAim = 0.8;
  static const lungeTime = 0.35;
  static const lungeRest = 2.2;
  static const lungeGap = 2.0;
  static const lungeTouch = 0.5;
  static const foulSeen = 1.0;
  static const dashSpeed = 9.0;

  /// The spiked balls fly at [spikedSpeed] and go for somebody in the share
  /// [spikedTemper] of their turns. A stormer within [hammerReach] sends one off
  /// at [hammerSpeed] for [hammerFlight] seconds, every [hammerRest] seconds at most.
  /// Whoever is hit is dazed and drops the ball. A drag holds an spiked ball
  /// or the tracker for [gripTime] seconds at most.
  static const spikedSpeed = 2.8;
  static const spikedTemper = 0.35;
  static const spikedHit = 0.4;
  static const spikedDaze = 0.9;
  static const stormerSpeed = 5.0;
  static const hammerReach = 2.2;
  static const hammerSpeed = 12.0;
  static const hammerFlight = 1.2;
  static const hammerHit = 0.45;
  static const hammerDaze = 1.4;
  static const hammerRest = 1.2;
  static const gripTime = 2.5;

  /// The winged ball shows itself first after [wingedFirst] seconds, then
  /// for [wingedShown] at a time with [wingedHidden] between. It flies at
  /// [wingedSpeed] and slows down as it tires. The player's tracker can be
  /// thrown at it within [trackerReach]; the other team's tries by itself
  /// after [rivalCatchFrom] seconds of play.
  static const wingedFirst = 50.0;
  static const wingedShown = 6.0;
  static const wingedHidden = 9.0;
  static const wingedSpeed = 4.4;
  static const wingedTiresFrom = 90.0;
  static const wingedTiresFor = 80.0;
  static const wingedReach = 0.3;
  static const trackerSpeed = 2.7;
  static const trackerReach = 1.9;
  static const trackerDashTime = 0.3;
  static const trackerRest = 3.0;
  static const rivalTrackerSpeed = 2.7;
  static const rivalWingedReach = 0.36;
  static const rivalTrackerError = 0.9;
  static const rivalTrackerRest = 3.4;
  static const rivalCatchFrom = 70.0;
  static const leaveSpeed = 6.0;

  // The camera keeps the island the ball stands on low on the screen.
  static const cameraAnchor = 0.24;
  static const cameraTime = 0.45;
  static const deathMargin = 0.6;

  static const perfectBase = 2;
  static const bounceBonus = 1;

  // Classic rounds travel: each world's road is [islandsPerWorld] islands
  // long, and a portal [endPortalRise] above the last one leads on.
  static const portalRadius = 0.8;
  static const portalSideGap = 2.6;
  static const islandsPerWorld = 12;

  /// Islands from one realm of the world tree to the next, and where time is
  /// short.
  static const islandsPerRealm = 8;
  static const islandsPerRealmShort = 2;
  static const endPortalRise = 2.6;
  static const warpTime = 1.1;
  static const warpSwitch = 0.5;
  static const portalAppearTime = 0.9;
  static const portalCloseTime = 0.5;

  // Now and then a stray portal opens right beside the ball as it lands on a
  // new island ([strayPortalChance] of the landings) and closes again after
  // [strayPortalTime] s. It hangs [strayPortalNear]..[strayPortalFar] u away.
  static const strayPortalChance = 0.05;
  static const strayPortalTime = 7.0;
  static const strayPortalNear = 2.1;
  static const strayPortalFar = 2.7;

  // A landing ball keeps [rollKeep] of its speed along the ground and rolls
  // on until friction (u/s² at home gravity) stops it. Slopes pull it down
  // ([rollInertia] of gravity along the slope, as for a solid ball), and it
  // rolls off island edges and cliffs. While it rolls it can still be
  // thrown, at [rollJumpScale] of the usual speed. A step steeper than
  // [rollWallSlope] turns it back like a wall.
  static const rollKeep = 0.45;
  static const rollFriction = 7.0;
  static const rollInertia = 5 / 7;
  static const rollStopSpeed = 0.15;
  static const rollJumpScale = 0.6;
  static const rollWallSlope = 2.5;

  // Ice Peak: the ice keeps more of the speed and slows it far less.
  static const iceKeep = 0.55;
  static const iceFriction = 4.0;

  // Ember Lands: lava starts [lavaLag] below the bottom of the screen and
  // rises at [lavaSpeed] u/s, a little faster every second, up to
  // [lavaSpeedMax]. It never falls further behind than [lavaLag].
  static const lavaLag = 2.5;
  static const lavaSpeed = 0.75;
  static const lavaAccel = 0.012;
  static const lavaSpeedMax = 1.4;

  // The volcano erupts every [eruptionEvery] s for [eruptionTime] s, and
  // the lava rises [eruptionBoost] times as fast meanwhile.
  static const eruptionEvery = 14.0;
  static const eruptionTime = 4.0;
  static const eruptionBoost = 1.8;

  // Olympus: a ball that comes down on the clouds faster than [springFrom]
  // is thrown up again with [springBack] of its speed.
  static const springFrom = 4.0;
  static const springBack = 0.5;

  // Asgard: the wind pushes at up to [windPush] u/s² and blows to and fro
  // every [windTurn] s.
  static const windPush = 5.0;
  static const windTurn = 9.0;

  // Atlantis: the share of its speed the ball loses to the water a second.
  static const waterDrag = 0.35;

  // The Sands of Ra: an island goes down at [sinkSpeed] u/s, faster by
  // [sinkGain] for every unit it has sunk, and falls apart at [sinkDepth].
  static const sinkSpeed = 0.16;
  static const sinkGain = 0.35;
  static const sinkDepth = 1.2;

  // The City of the Sun: islands glide [sweepX] u to each side, and at
  // [sweepAiming] of their pace while the player aims.
  static const sweepX = 0.8;
  static const sweepAiming = 0.15;

  // Under the sky of Tengri and in Midgard whole rows of islands go round, at
  // [turnSpeed] u/s, one row to the right and the next to the left.
  static const turnSpeed = 0.7;

  // Svartalfheim: islands go [liftY] u up and as far down, once in
  // [liftTime] s, and hold nearly still at the same [sweepAiming].
  static const liftY = 0.4;
  static const liftTime = 5.0;

  // The Corsair Sea: decks heel over by up to [heelMost] (rise over run), to
  // and fro once in [heelTime] s, level for a while in between. They are wet:
  // a ball rolls with [deckGrip] of the usual friction, until the player aims.
  static const heelMost = 0.17;
  static const heelTime = 6.4;
  static const deckGrip = 0.3;

  // The Running Track: a belt carries a resting ball at [beltSpeed] u/s, and
  // at [sweepAiming] of that while the player aims.
  static const beltSpeed = 0.4;

  // The black land: every [watchEvery] s the beam of the tower crosses the
  // screen in [watchTime] s, after a warning of [watchWarning] s. An island it
  // finds the ball resting on holds for [watchCrumble] s more.
  static const watchEvery = 9.0;
  static const watchTime = 2.6;
  static const watchWarning = 1.8;
  static const watchCrumble = 1.8;

  /// The Jungle Game: islands from one throw of the dice to the next.
  static const diceIslands = 3;

  // A sprint starts with [sprintTime] s, the most there can be; a new
  // island gives [sprintIsland] back and a portal [sprintPortal].
  static const sprintTime = 40.0;
  static const sprintIsland = 1.5;
  static const sprintPortal = 6.0;

  static const debugInput = bool.fromEnvironment('HOOPFLICK_DEBUG');
  static const debugEventLimit = 4;
  static const debugFontSize = 11.0;
  static const debugPadding = 8.0;
  static const debugBackgroundColor = 0xE6FFFFFF;

  static const squashTime = 0.16;
  static const squashAmount = 0.28;
  static const islandDipTime = 0.3;
  static const islandDip = 0.07;
  static const ballSpin = 1.2;
  static const ballSpriteInset = 0.035;
  static const backgroundColor = 0xFFE8E8E8;
  static const textColor = 0xFF757575;
  static const scoreColor = 0x26000000;
  static const hudPadding = 24.0;
  static const labelSize = 12.0;
  static const scoreSize = 112.0;
}
