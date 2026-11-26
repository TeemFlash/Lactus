import 'dart:convert';
import 'dart:ui' show FrameTiming;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/game_screen.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/input_widget_test.dart' show startClassic;

Map<String, num> _distribution(List<Duration> durations) {
  final values = durations.map((v) => v.inMicroseconds / 1000).toList()..sort();
  return {
    'mean_ms': values.reduce((a, b) => a + b) / values.length,
    'p50_ms': values[values.length ~/ 2],
    'p95_ms': values[(values.length * .95).floor()],
    'p99_ms': values[(values.length * .99).floor()],
    'max_ms': values.last,
    'over_16_67_ms': values.where((v) => v > 16.67).length,
    'over_50_ms': values.where((v) => v > 50).length,
    'over_100_ms': values.where((v) => v > 100).length,
  };
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('20 captures render with real preloaded sound and haptics', (
    tester,
  ) async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    final profile = PlayerProfile();
    final feedback = GameFeedback(soundEnabled: true, vibrationEnabled: true);
    await feedback.load();
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          profile: profile,
          feedback: feedback,
          debugInput: false,
        ),
      ),
    );
    final game = tester
        .state<GameWidgetState<HoopFlickGame>>(
          find.byType(GameWidget<HoopFlickGame>),
        )
        .currentGame;
    await game.toBeLoaded();
    await tester.pump(const Duration(milliseconds: 200));
    await startClassic(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.paused, isFalse);
    expect(profile.soundEnabled, isTrue);
    expect(profile.vibrationEnabled, isTrue);
    // Flush startup frame batches before measuring capture/render/audio together.
    await tester.pump(const Duration(seconds: 2));
    final timings = <FrameTiming>[];
    void recordTimings(List<FrameTiming> frames) => timings.addAll(frames);
    binding.addTimingsCallback(recordTimings);
    final captureWallMs = <int>[];
    try {
      for (var shot = 0; shot < 20; shot++) {
        final core = game.core;
        expect(core.state, GameState.idle);
        expect(core.beginAim(const Vec2.zero()), isTrue);
        expect(core.releaseAim(const Vec2(0, -2)), isTrue);
        // Deterministic entry exercises real sensors, score UI, net/camera and audio.
        // Positioning removes aim selection from this rendering performance test.
        core.ball.position = core.activeHoop.position + const Vec2(0, .5);
        core.ball.velocity = const Vec2(0, -4);
        final stopwatch = Stopwatch()..start();
        var sawCapture = false;
        for (var frame = 0; frame < 100; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          sawCapture |= core.state == GameState.caught;
          if (core.state == GameState.idle && core.baskets == shot + 1) break;
        }
        stopwatch.stop();
        captureWallMs.add(stopwatch.elapsedMilliseconds);
        expect(sawCapture, isTrue, reason: 'shot $shot must render CAUGHT');
        expect(core.baskets, shot + 1);
        expect(core.state, GameState.idle);
        expect(game.paused, isFalse);
        expect(tester.takeException(), isNull);
      }
      await tester.pump(const Duration(seconds: 2));
    } finally {
      binding.removeTimingsCallback(recordTimings);
    }
    expect(timings, isNotEmpty, reason: 'No engine FrameTiming data received');
    expect(game.core.baskets, greaterThanOrEqualTo(10));
    final report = <String, Object>{
      'mode': kProfileMode ? 'profile' : (kReleaseMode ? 'release' : 'debug'),
      'scenario': '20 real capture/render cycles; native audio+haptics enabled',
      'baskets': game.core.baskets,
      'score': game.core.score,
      'frame_count': timings.length,
      'build': _distribution(timings.map((t) => t.buildDuration).toList()),
      'raster': _distribution(timings.map((t) => t.rasterDuration).toList()),
      'total_span': _distribution(timings.map((t) => t.totalSpan).toList()),
      'capture_wall_ms': captureWallMs,
      'note': 'Emulator results do not establish physical phone performance.',
    };
    binding.reportData = {...?binding.reportData, 'catch_performance': report};
    debugPrint(
      'HOOPFLICK_CATCH_PERFORMANCE ${jsonEncode(report)}',
      wrapWidth: 100000,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await feedback.dispose();
    profile.dispose();
  });
}
