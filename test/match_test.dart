import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';
import 'match_bot.dart';

void main() {
  const dt = GameConfig.fixedDt;

  /// A classic round that has ridden a portal into the Wizard Stadium from the
  /// first island at home.
  GameSession inArena({int seed = 17, bool match = true}) {
    final core = GameSession(seed: seed)
      ..resize(20)
      ..portalsEnabled = true
      ..strayPortalChance = 0
      ..matchesEnabled = match;
    core.reset();
    jumpToNext(core);
    core.update(GameConfig.cameraTime + 0.05);
    final portal = core.openPortal(destination: WorldId.stadium);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 1);
    core.ball.velocity = const Vec2(0, 8);
    core.update(GameConfig.warpTime + 0.2);
    core.resize(8.2); // the phone turned on its side
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    return core;
  }

  /// A match whose balls have been let go, everybody out of the way but
  /// whom a test puts elsewhere.
  SkyMatch playing({int seed = 3, int home = 0, int away = 0}) {
    final match = SkyMatch(seed: seed, homePoints: home, awayPoints: away);
    while (match.phase == MatchPhase.waking) {
      match.tick(dt);
    }
    for (final flyer in match.flyers) {
      flyer.position = Vec2(
        flyer.team == Team.home ? 1.5 : GameConfig.arenaWidth - 1.5,
        8.2,
      );
    }
    match.spikedBalls[0].position = const Vec2(1, 2.4);
    match.spikedBalls[1].position = const Vec2(16.8, 2.4);
    return match;
  }

  Flyer one(SkyMatch match, Team team, Role role, [int number = 0]) =>
      match.flyers.firstWhere(
        (f) => f.team == team && f.role == role && f.number == number,
      );

  void hold(SkyMatch match, Flyer flyer) {
    match
      ..holder = flyer
      ..heldSince = match.time;
  }

  void loose(SkyMatch match, Vec2 at, Vec2 velocity) {
    match
      ..holder = null
      ..ball = at
      ..ballVelocity = velocity;
  }

  test('seven a side: three strikers, two stormers, a warden, a tracker', () {
    final match = SkyMatch(seed: 1);
    for (final team in Team.values) {
      int count(Role role) =>
          match.flyers.where((f) => f.team == team && f.role == role).length;
      expect([for (final role in Role.values) count(role)], [3, 2, 1, 1]);
      expect(ringsOf(team), hasLength(3));
      expect(
        ringsOf(team)[1].y,
        greaterThan(ringsOf(team)[0].y),
        reason: 'the middle one stands higher',
      );
    }
    expect(match.spikedBalls, hasLength(2));
  });

  test('the red ball through any ring is ten points, and the warden of the '
      'team that conceded brings it back', () {
    for (final team in Team.values) {
      for (final ring in ringsOf(team.other)) {
        final match = playing();
        loose(
          match,
          ring - Vec2(team.forward * 0.1, 0),
          Vec2(team.forward * 12.0, 0),
        );
        match.tick(dt);
        match.tick(dt);
        expect(match.pointsOf(team), 10);
        expect(match.pointsOf(team.other), 0);
        expect(match.phase, MatchPhase.goal);
        while (match.phase == MatchPhase.goal) {
          match.tick(dt);
        }
        expect(match.holder, one(match, team.other, Role.warden));
      }
    }
  });

  test('a throw beside the ring is no goal', () {
    final match = playing();
    final ring = ringsOf(Team.away)[1];
    loose(match, ring + const Vec2(-0.1, 0.6), const Vec2(12, 0));
    match.tick(dt);
    match.tick(dt);
    expect(match.homePoints, 0);
    expect(match.phase, MatchPhase.play);
  });

  test('a warden in the way saves', () {
    final match = playing();
    final ring = ringsOf(Team.away)[0];
    final warden = one(match, Team.away, Role.warden)
      ..position = ring - const Vec2(0.7, 0);
    loose(match, ring - const Vec2(1.6, 0), const Vec2(12, 0));
    for (var i = 0; i < 30 && match.holder == null; i++) {
      match.tick(dt);
    }
    expect(match.holder, warden);
    expect(match.homePoints, 0);
  });

  test('only a tracker catches the winged ball; it is worth 150 and ends the '
      'match', () {
    final match = playing()..played = GameConfig.wingedFirst + 0.1;
    for (final role in [Role.striker, Role.stormer, Role.warden]) {
      one(match, Team.home, role)
        ..position = match.winged
        ..dashUntil = match.time + 1;
    }
    match.tick(dt);
    expect(match.over, isFalse);
    one(match, Team.home, Role.tracker)
      ..position = match.winged
      ..dashUntil = match.time + 1;
    match.tick(dt);
    expect(match.over, isTrue);
    expect(match.homePoints, 150);
    expect(match.won, isTrue);
  });

  test('the points decide, whoever caught the winged ball', () {
    for (final (home, won) in [(140, false), (170, true)]) {
      final match = playing(home: home);
      one(match, Team.away, Role.tracker)
        ..position = match.winged
        ..dashUntil = match.time + 1;
      match.tick(dt);
      expect(match.over, isTrue);
      expect(match.awayPoints, 150);
      expect(match.won, won);
    }
  });

  test('a match has no clock: it goes on until the winged ball is caught', () {
    final match = SkyMatch(seed: 8);
    while (match.time < 240) {
      for (final flyer in match.flyers) {
        if (flyer.role == Role.tracker) flyer.dazedUntil = match.time + 1;
      }
      match.tick(dt);
    }
    expect(match.over, isFalse);
  });

  test('a spiked ball sent by a hammer knocks the ball from an opponent, '
      'never from its own side', () {
    for (final team in Team.values) {
      final match = playing();
      final target = one(match, team, Role.striker)
        ..position = const Vec2(9, 5);
      hold(match, target);
      match.spikedBalls[0]
        ..position = const Vec2(8, 5)
        ..velocity = const Vec2(GameConfig.hammerSpeed, 0)
        ..sentBy = Team.home
        ..sentUntil = match.time + 1;
      for (var i = 0; i < 20; i++) {
        match.tick(dt);
      }
      expect(target.dazed(match.time), team == Team.away);
      expect(match.holder == target, team == Team.home);
    }
  });

  test('spiked balls go for both teams by themselves, but not for those '
      'with hammers', () {
    final match = playing();
    for (final (team, role, hit) in [
      (Team.home, Role.striker, true),
      (Team.away, Role.striker, true),
      (Team.home, Role.stormer, false),
    ]) {
      final flyer = one(match, team, role)..position = const Vec2(9, 6);
      match.spikedBalls[0]
        ..position = const Vec2(9.1, 6)
        ..struckAt = -10
        ..sentBy = null;
      match.tick(dt);
      expect(flyer.dazed(match.time), hit, reason: '$team $role');
      flyer.position = const Vec2(3, 2.5);
    }
  });

  /// A match in which one of the other team lunges at the home striker who
  /// has the ball.
  (SkyMatch, Flyer, Flyer) lunge() {
    final match = playing();
    final mine = one(match, Team.home, Role.striker)
      ..position = const Vec2(9, 5);
    final theirs = one(match, Team.away, Role.striker)
      ..position = const Vec2(10.4, 5);
    hold(match, mine);
    match.tick(dt);
    for (var i = 0; i < 600 && theirs.windUp == null; i++) {
      mine.position = const Vec2(9, 5);
      theirs.position = const Vec2(10.4, 5);
      match.tick(dt);
    }
    expect(theirs.windUp, isNotNull);
    return (match, mine, theirs);
  }

  test('an opponent winds up before it takes the ball', () {
    final (match, mine, theirs) = lunge();
    final since = match.time;
    while (match.holder == mine && match.time < since + 2) {
      mine.position = const Vec2(9, 5);
      match.tick(dt);
    }
    expect(match.holder, theirs);
    expect(match.time - since, greaterThan(GameConfig.lungeAim));
  });

  test('ramming a striker who has thrown the ball already is a foul: a free '
      'throw against the warden alone', () {
    final (match, mine, theirs) = lunge();
    while (theirs.windUp != null) {
      mine.position = const Vec2(9, 5);
      match.tick(dt);
    }
    expect(match.grip(), isTrue);
    match.fling(const Vec2(-0.5, 0.5));
    for (var i = 0; i < 60 && match.phase == MatchPhase.play; i++) {
      mine.position = const Vec2(9, 5);
      match.tick(dt);
    }
    expect(match.phase, MatchPhase.penalty);
    expect(match.holder, mine);
    expect(match.control!.control, Control.ball);
    // Nobody but the warden is in the way, and only it may take the ball.
    match
      ..grip()
      ..fling(const Vec2(0.2, 0.2));
    while (match.phase == MatchPhase.penalty) {
      match.tick(dt);
    }
    expect(match.holder?.role, Role.warden);
    expect(match.holder?.team, Team.away);
  });

  test('a drag throws the ball, a spiked ball or the tracker, as the match has '
      'it', () {
    final match = playing()..played = 10;
    final striker = one(match, Team.home, Role.striker)
      ..position = const Vec2(8, 5);
    hold(match, striker);
    match.tick(dt);
    expect(match.control!.control, Control.ball);
    expect(match.control!.flyer, striker);
    // Theirs: a stormer near a spiked ball can send it.
    hold(match, one(match, Team.away, Role.striker));
    one(match, Team.home, Role.stormer).position = const Vec2(9, 4);
    match.spikedBalls[0].position = const Vec2(9.8, 4);
    expect(match.control!.control, Control.spiked);
    expect(match.grip(), isTrue);
    expect(match.fling(const Vec2(0, 0.4)), isTrue);
    expect(match.spikedBalls[0].sentBy, Team.home);
    expect(
      match.spikedBalls[0].velocity.y,
      closeTo(GameConfig.hammerSpeed, 1e-9),
    );
    // The winged ball goes before everything.
    match.played = GameConfig.wingedFirst + 1;
    final tracker = one(match, Team.home, Role.tracker)
      ..position = match.winged - const Vec2(1.2, 0);
    expect(match.control!.control, Control.tracker);
    match
      ..grip()
      ..fling(const Vec2(1, 0));
    expect(tracker.dashing(match.time), isTrue);
    expect(match.control?.control, isNot(Control.tracker));
  });

  test('nobody leaves the arena, and the same seed plays the same match', () {
    List<double> play() {
      final match = SkyMatch(seed: 21);
      final bot = MatchBot(match, seed: 4);
      while (!match.over && match.time < 60) {
        bot.play();
        match.tick(dt);
        for (final at in [
          for (final flyer in match.flyers) flyer.position,
          for (final spiked in match.spikedBalls) spiked.position,
          match.winged,
          match.ball,
        ]) {
          expect(at.isFinite, isTrue);
          expect(at.x, inInclusiveRange(0, GameConfig.arenaWidth));
          expect(
            at.y,
            inInclusiveRange(GameConfig.arenaGround, GameConfig.arenaHeight),
          );
        }
      }
      return [match.time, match.ball.x, match.homePoints * 1.0];
    }

    expect(play(), play());
  });

  test('a fair player mostly wins, one who does nothing loses', () {
    var won = 0;
    var goals = 0;
    final lengths = <double>[];
    for (var seed = 0; seed < 20; seed++) {
      final match = SkyMatch(seed: seed * 91 + 7);
      final bot = MatchBot(match, skill: 0.6, seed: seed);
      while (!match.over) {
        bot.play();
        match.tick(dt);
        expect(match.time, lessThan(400));
      }
      if (match.won) won++;
      goals += match.homePoints ~/ 10;
      lengths.add(match.played);
      final idle = SkyMatch(seed: seed * 91 + 7);
      while (!idle.over) {
        idle.tick(dt);
        expect(idle.time, lessThan(400));
      }
      expect(idle.won, isFalse, reason: 'seed $seed');
    }
    expect(won, inInclusiveRange(11, 19));
    expect(goals, greaterThan(40));
    lengths.sort();
    expect(lengths[10], inInclusiveRange(50, 130));
  });

  test('a goal counts for the round like a landing there', () {
    final core = inArena();
    core.update(GameConfig.matchWake + 0.1);
    final score = core.score;
    loose(
      core.match!,
      ringsOf(Team.away)[1] - const Vec2(0.1, 0),
      const Vec2(12, 0),
    );
    core.update(dt * 2);
    expect(core.match!.homePoints, 10);
    expect(core.score, score + core.world.scoreMultiplier);
    expect(core.lastAward!.points, core.world.scoreMultiplier);
  });

  test('drags reach the match, dots and all', () {
    final core = inArena();
    expect(core.beginAim(const Vec2.zero()), isFalse, reason: 'not yet');
    core.update(GameConfig.matchWake + 0.1);
    final match = core.match!;
    hold(match, one(match, Team.home, Role.striker));
    expect(core.beginAim(const Vec2.zero()), isTrue);
    core.moveAim(const Vec2(-2, -1));
    expect(core.previewTrajectory(), hasLength(GameConfig.previewDots));
    expect(core.previewTrajectory().last.x, greaterThan(match.ball.x));
    expect(core.releaseAim(const Vec2(-2, -1)), isTrue);
    expect(match.holder, isNull);
    expect(match.ballVelocity.x, greaterThan(0));
    expect(core.state, GameState.idle);
    // A tap throws nothing.
    hold(match, one(match, Team.home, Role.striker));
    core.beginAim(const Vec2.zero());
    expect(core.releaseAim(const Vec2(0.01, 0)), isFalse);
    expect(match.holder, isNotNull);
    // Losing the ball lets the aim go.
    core.beginAim(const Vec2.zero());
    match.holder!.dazedUntil = match.time + 1;
    core.update(dt * 2);
    expect(core.state == GameState.aiming, match.control != null);
  });

  test('a match that is won opens the portal onwards', () {
    final core = inArena();
    winMatch(core);
    final portal = core.portal!;
    expect(core.matchOn, isFalse);
    expect(portal.destination, isNot(WorldId.stadium));
    expect(portal.x, closeTo(core.worldWidth / 2, 1e-6));
    core.update(5);
    expect(core.match, isNull, reason: 'they have flown off');
    expect(core.state, GameState.idle);
    // Saved now, the portal is open again when the round is restored.
    final again = GameSession(seed: 17)
      ..resize(8.2)
      ..portalsEnabled = true
      ..strayPortalChance = 0;
    expect(again.restore(core.snapshot()!), isTrue);
    expect(again.match, isNull);
    expect(again.portal!.destination, portal.destination);
    // Through the portal the climb starts from the hill with the score it
    // had.
    final score = core.score;
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 1);
    core.ball.velocity = const Vec2(0, 8);
    core.update(GameConfig.warpTime + 0.3);
    core.resize(20);
    expect(core.world, portal.destination);
    expect(core.worldWidth, GameConfig.worldWidth);
    expect(core.score, score);
    for (var hop = 0; hop < 3; hop++) {
      jumpToNext(core);
      core.update(GameConfig.cameraTime + 0.05);
    }
    expect(core.score, greaterThan(score));
  });

  test('a match that is lost ends the round', () {
    final core = inArena();
    winMatch(core, team: Team.away);
    expect(core.state, GameState.gameOver);
    expect(core.portal, isNull);
    expect(core.match!.won, isFalse);
    core.update(5);
    expect(core.state, GameState.gameOver);
  });

  test('a round saved in a match carries on with its points', () {
    final core = inArena();
    core.update(12);
    core.match!
      ..homePoints = 30
      ..awayPoints = 20;
    final played = core.match!.played;
    GameSession restored(Map<String, Object?> save) {
      final again = GameSession(seed: 17)
        ..resize(8.2)
        ..portalsEnabled = true
        ..strayPortalChance = 0;
      expect(again.restore(save), isTrue);
      expect(again.world, WorldId.stadium);
      expect(again.matchOn, isTrue);
      return again;
    }

    final save = core.snapshot()!;
    final match = restored(save).match!;
    expect((match.homePoints, match.awayPoints), (30, 20));
    expect(match.played, closeTo(played, 1e-9));
    // One saved before there were matches starts a new one.
    save
      ..remove('match')
      ..['chase'] = 12.5;
    expect(restored(save).match!.homePoints, 0);
  });

  test('matches are only in the arena, and can be left out', () {
    final calm = inArena(match: false);
    expect(calm.match, isNull);
    final core = GameSession(seed: 17)..resize(20);
    core.reset();
    expect(core.match, isNull);
    for (final world in WorldId.values) {
      expect(world.plays, world == WorldId.stadium, reason: world.name);
    }
  });

  test('in mid-air the ball can be thrown again, so many times', () {
    final core = inArena(match: false);
    void fling(Vec2 drag) {
      expect(core.beginAim(const Vec2.zero()), isTrue);
      expect(core.releaseAim(drag), isTrue);
    }

    expect(core.airThrows, 0);
    fling(const Vec2(1, -2));
    for (var left = GameConfig.arenaAirThrows; left > 0; left--) {
      expect(core.airThrows, left);
      core.update(0.3);
      // It flies on while the next throw is aimed.
      expect(core.beginAim(const Vec2.zero()), isTrue);
      final before = core.ball.position;
      core.moveAim(const Vec2(-1, -2));
      expect(core.previewTrajectory(), isNotEmpty);
      core.update(0.1);
      final from = core.ball.position;
      expect((from - before).length, greaterThan(0.1));
      expect(core.releaseAim(const Vec2(-1, -2)), isTrue);
      expect(core.ball.position, from, reason: 'thrown from where it is');
      expect(core.ball.velocity.x, greaterThan(0));
      expect(core.ball.velocity.y, greaterThan(0));
    }
    expect(core.airThrows, 0);
    core.update(0.1);
    expect(core.beginAim(const Vec2.zero()), isFalse);
    settle(core);
    expect(core.state, GameState.idle);
    expect(core.ball.position.y, closeTo(GameConfig.arenaGround + 0.24, 0.3));
    fling(const Vec2(0, -2));
    expect(core.airThrows, GameConfig.arenaAirThrows, reason: 'all back');
  });

  test('an aim begun in mid-air goes on from the grass', () {
    final core = inArena(match: false);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    core.update(0.1);
    expect(core.beginAim(const Vec2.zero()), isTrue);
    core.moveAim(const Vec2(0, -2));
    while (core.airborne) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.state, GameState.aiming);
    expect(core.releaseAim(const Vec2(0, -2)), isTrue);
    expect(core.airThrows, GameConfig.arenaAirThrows);
    // And one that is given up in mid-air lets it fly on.
    core.update(0.1);
    core.beginAim(const Vec2.zero());
    core.cancelAim();
    expect(core.state, GameState.flying);
  });

  test('the ball is small in the arena, and full size elsewhere', () {
    final core = inArena(match: false);
    expect(core.ballRadius * arenaPixels, closeTo(14, 0.01));
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    settle(core);
    expect(
      core.ball.position.y,
      closeTo(GameConfig.arenaGround + core.ballRadius, 1e-6),
    );
    core.reset();
    expect(core.ballRadius, GameConfig.ballRadius);
  });
}
