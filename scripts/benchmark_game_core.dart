// Run with Dart directly; this measures core CPU work, not Flutter/GPU/audio.
import 'dart:convert';
import 'dart:io';

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import '../test/island_helpers.dart';

const landings = 1000;
const frameDt = 1 / 60;
final timerFrequency = Stopwatch().frequency;

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Map<String, num> statistics(List<int> ticks) {
  ticks.sort();
  double microseconds(num value) =>
      value * Duration.microsecondsPerSecond / timerFrequency;
  return {
    'samples': ticks.length,
    'mean_us': microseconds(ticks.reduce((a, b) => a + b) / ticks.length),
    'p50_us': microseconds(ticks[ticks.length ~/ 2]),
    'p95_us': microseconds(ticks[(ticks.length * .95).floor()]),
    'p99_us': microseconds(ticks[(ticks.length * .99).floor()]),
    'max_us': microseconds(ticks.last),
  };
}

void main() {
  final game = GameSession(seed: 20261124)..resize(20);
  final landingTicks = <int>[];
  final flyingTicks = <int>[];
  final cameraFrames = <int>[];
  final idleTicks = <int>[];
  final flightSeconds = <double>[];
  final stopwatch = Stopwatch();
  final fullRun = Stopwatch()..start();
  // Warm up the same path before collecting JIT measurements.
  for (var hop = -200; hop < landings; hop++) {
    require(game.state == GameState.idle, 'hop $hop not ready');
    final target = game.nextIsland;
    require(target != null, 'hop $hop has no island above');
    require(game.beginAim(const Vec2.zero()), 'hop $hop aim failed');
    require(game.releaseAim(dragOnto(game, target!)), 'hop $hop failed');
    final start = game.simulationTime;
    var ticks = 0;
    while (game.state == GameState.flying && ticks++ < 600) {
      stopwatch
        ..reset()
        ..start();
      game.update(GameConfig.fixedDt);
      stopwatch.stop();
      if (hop >= 0) {
        (game.state == GameState.idle ? landingTicks : flyingTicks).add(
          stopwatch.elapsedTicks,
        );
      }
    }
    require(game.state == GameState.idle, 'hop $hop did not land');
    require(identical(game.standing, target), 'hop $hop missed its island');
    require(game.ball.position.isFinite, 'hop $hop ball is nonfinite');
    if (hop >= 0) flightSeconds.add(game.simulationTime - start);
    // The camera glides up after a landing; the ball is ready meanwhile.
    for (var frame = 0; frame * frameDt < GameConfig.cameraTime; frame++) {
      stopwatch
        ..reset()
        ..start();
      game.update(frameDt);
      stopwatch.stop();
      if (hop >= 0) cameraFrames.add(stopwatch.elapsedTicks);
    }
    stopwatch
      ..reset()
      ..start();
    game.update(frameDt);
    stopwatch.stop();
    if (hop >= 0) idleTicks.add(stopwatch.elapsedTicks);
  }
  fullRun.stop();
  require(landingTicks.length == landings, 'wrong landing sample count');
  require(game.misses == 0, 'the bot missed an island');
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'runtime': Platform.version,
      'os': Platform.operatingSystem,
      'processors': Platform.numberOfProcessors,
      'mode': 'Dart VM JIT, 200 warmup + 1000 measured island landings',
      'landing_tick': statistics(landingTicks),
      'other_flying_tick': statistics(flyingTicks),
      'camera_frame_60hz': statistics(cameraFrames),
      'idle_frame_60hz': statistics(idleTicks),
      'islands_alive_at_end': game.islands.length,
      'flight_ms': {
        'min': flightSeconds.reduce((a, b) => a < b ? a : b) * 1000,
        'max': flightSeconds.reduce((a, b) => a > b ? a : b) * 1000,
      },
      'score': game.score,
      'wall_ms_including_warmup': fullRun.elapsedMicroseconds / 1000,
    }),
  );
}
