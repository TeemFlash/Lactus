import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/admin_gate.dart';
import 'package:hoop_flick/data/customization_catalog.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/game_screen.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dimensions_test.dart' show run;
import 'island_helpers.dart';

/// A gate of the tests' own: the real password is nowhere in the project.
final gate = AdminGate(
  salt: 'test',
  rounds: 2,
  hash: AdminGate.hashOf('open sesame', salt: 'test', rounds: 2),
);

class _Silent extends GameFeedback {
  @override
  Future<void> load() async {}
}

GameSession tuned(GameTuning tuning, {WorldId world = WorldId.home}) =>
    GameSession(seed: 3)
      ..strayPortalChance = 0
      ..tuning = tuning
      ..resize(20)
      ..reset(world: world);

void main() {
  test('the hash is the standard PBKDF2 one', () {
    // A published test vector: password, salt, 4096 rounds.
    expect(
      AdminGate.hashOf('password', salt: 'salt', rounds: 4096),
      'xeR41ZKIyEGqUw22hFxMjZYok6ABzk4RpJY4c6qYE0o=',
    );
    expect(gate.opens('open sesame'), isTrue);
    expect(gate.opens('open sesam'), isFalse);
    expect(const AdminGate().opens(''), isFalse);
  });

  test('knobs change the game and keep records out', () {
    const plain = GameTuning();
    expect(plain.plain, isTrue);
    expect(tuned(plain).tuned, isFalse);
    final heavy = tuned(plain.withValue(TuningKnob.gravity, 2));
    expect(heavy.gravity, GameConfig.gravity * 2);
    expect(heavy.tuned, isTrue);
    final wide = tuned(plain.withValue(TuningKnob.islandSize, 2));
    expect(
      wide.nextIsland!.halfWidth,
      greaterThan(tuned(plain).nextIsland!.halfWidth * 1.5),
    );
    final near = tuned(plain.withValue(TuningKnob.road, 3))
      ..portalsEnabled = true
      ..reset();
    for (var i = 0; i < 3; i++) {
      jumpToNext(near, roll: false);
    }
    expect(near.standing!.end, isTrue);
    final rich = tuned(plain.withValue(TuningKnob.points, 10));
    final poor = tuned(plain);
    jumpToNext(rich, roll: false);
    jumpToNext(poor, roll: false);
    expect(rich.score, poor.score * 10);
    // A value past its end is held there, and 1 is no change at all.
    expect(plain.withValue(TuningKnob.points, 99)[TuningKnob.points], 10);
    expect(plain.withValue(TuningKnob.gravity, 1).plain, isTrue);
  });

  test('an immortal ball comes back from every fall and from the lava', () {
    final core = tuned(const GameTuning(immortal: true), world: WorldId.fire);
    jumpToNext(core, roll: false);
    run(core, 90);
    expect(core.state, isNot(GameState.gameOver));
  });

  test('without recharge a power is always there', () {
    final core = tuned(const GameTuning().withValue(TuningKnob.cooldown, 0))
      ..power = BallPower.golden;
    jumpToNext(core, roll: false);
    core
      ..beginAim(const Vec2.zero())
      ..releaseAim(const Vec2(0, -3));
    for (var i = 0; i < 4; i++) {
      run(core, 0.1);
      expect(core.beginAim(const Vec2.zero()), isTrue);
      expect(core.releaseAim(const Vec2(0, -3)), isTrue);
    }
  });

  test('balls open with worlds, and all of them with the panel', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final profile = PlayerProfile(preferences: preferences);
    bool open(String id) =>
        profile.isOpen(ballStyles.firstWhere((ball) => ball.id == id));
    expect(open('classic'), isTrue);
    expect(open('galaxy'), isFalse);
    await profile.passWorld(WorldId.moon);
    expect(open('galaxy'), isTrue);
    await profile.setAdminOpen(true);
    expect(ballStyles.every(profile.isOpen), isTrue);
    await profile.selectBall('retro');
    await profile.setTuning(
      const GameTuning(immortal: true).withValue(TuningKnob.lava, 0.5),
    );
    final again = PlayerProfile(preferences: preferences);
    expect(again.adminOpen, isTrue);
    expect(again.tuning.immortal, isTrue);
    expect(again.tuning[TuningKnob.lava], 0.5);
    // Locked again, the game is its own and the ball a ball that is open.
    await again.setAdminOpen(false);
    expect(again.tuning.plain, isTrue);
    expect(again.selectedBall, 'classic');
    expect(again.passedWorlds, {WorldId.moon});
    await again.setBallsByWorlds(false);
    expect(ballStyles.every(again.isOpen), isTrue);
  });

  test('a ball picked before balls had to be opened stays', () {
    SharedPreferences.setMockInitialValues({
      'hoopflick.profile': '{"version":1,"selectedBall":"retro"}',
    });
    return SharedPreferences.getInstance().then((preferences) async {
      final profile = PlayerProfile(preferences: preferences);
      expect(profile.selectedBall, 'retro');
      await profile.selectBall('classic');
      final again = PlayerProfile(preferences: preferences);
      expect(again.isOpen(ballStyles[8]), isTrue);
      expect(again.isOpen(ballStyles[9]), isFalse);
    });
  });

  testWidgets('the panel opens with the password and changes the game', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 860);
    addTearDown(tester.view.reset);
    final profile = PlayerProfile();
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          profile: profile,
          feedback: _Silent(),
          adminGate: gate,
        ),
      ),
    );
    final game = tester
        .state<GameWidgetState<HoopFlickGame>>(
          find.byType(GameWidget<HoopFlickGame>),
        )
        .currentGame;
    await tester.runAsync(() async => game.toBeLoaded());
    await tester.pump();
    Future<void> tap(String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(Key(key)));
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tap('open-settings');
    await tap('open-admin');
    expect(find.byKey(const Key('admin-immortal')), findsNothing);
    await tester.enterText(find.byKey(const Key('admin-password')), 'guess');
    await tap('admin-enter');
    expect(find.text('Неверный пароль'), findsOneWidget);
    expect(profile.adminOpen, isFalse);
    await tester.enterText(
      find.byKey(const Key('admin-password')),
      'open sesame',
    );
    await tap('admin-enter');
    expect(profile.adminOpen, isTrue);
    await tap('admin-immortal');
    expect(game.core.tuning.immortal, isTrue);
    await tester.ensureVisible(find.byKey(const Key('knob-gravity')));
    await tester.drag(
      find.descendant(
        of: find.byKey(const Key('knob-gravity')),
        matching: find.byType(Slider),
      ),
      const Offset(400, 0),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(game.core.tuning[TuningKnob.gravity], TuningKnob.gravity.most);
    expect(tester.takeException(), isNull);
    await tap('admin-reset');
    expect(game.core.tuning.plain, isTrue);
    await tap('visit-muspelheim');
    expect(game.core.world, WorldId.asgard);
    expect(game.core.realm, Realm.muspelheim);
    expect(find.byKey(const Key('menu-admin')), findsNothing);
    game.pauseEngine();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    profile.dispose();
  });
}
