// Run with Dart directly; this measures core CPU work, not Flutter/GPU/audio.
import 'dart:convert';
import 'dart:io';

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

const captures = 1000;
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
  final captureTicks = <int>[];
  final flyingTicks = <int>[];
  final settlingFrames = <int>[];
  final idleTicks = <int>[];
  final inputLockSeconds = <double>[];
  final stopwatch = Stopwatch();
  final fullRun = Stopwatch()..start();
  // Warm up the same path before collecting JIT measurements.
  for (var shot = -200; shot < captures; shot++) {
    require(game.state == GameState.idle, 'shot $shot not ready');
    require(game.beginAim(const Vec2.zero()), 'shot $shot aim failed');
    require(game.releaseAim(const Vec2(0, -2)), 'shot $shot launch failed');
    // Deterministic downward entry isolates capture from shot selection.
    game.ball.position = game.activeHoop.position + const Vec2(0, .1);
    game.ball.velocity = const Vec2(0, -8);
    var ticks = 0;
    while (game.state == GameState.flying && ticks++ < 120) {
      stopwatch
        ..reset()
        ..start();
      game.update(GameConfig.fixedDt);
      stopwatch.stop();
      if (shot >= 0) {
        (game.state == GameState.caught ? captureTicks : flyingTicks).add(
          stopwatch.elapsedTicks,
        );
      }
    }
    require(game.state == GameState.caught, 'shot $shot did not capture');
    require(game.ball.velocity.length == 0, 'shot $shot did not stop');
    final start = game.simulationTime;
    var frames = 0;
    while (game.state == GameState.caught && frames++ < 120) {
      require(
        !game.beginAim(const Vec2.zero()),
        'caught aim unexpectedly accepted',
      );
      stopwatch
        ..reset()
        ..start();
      game.update(frameDt);
      stopwatch.stop();
      if (shot >= 0) settlingFrames.add(stopwatch.elapsedTicks);
    }
    require(game.state == GameState.idle, 'shot $shot never unlocks');
    require(game.ball.position.isFinite, 'shot $shot ball is nonfinite');
    if (shot >= 0) inputLockSeconds.add(game.simulationTime - start);
    stopwatch
      ..reset()
      ..start();
    game.update(frameDt);
    stopwatch.stop();
    if (shot >= 0) idleTicks.add(stopwatch.elapsedTicks);
  }
  fullRun.stop();
  require(captureTicks.length == captures, 'wrong capture sample count');
  require(
    inputLockSeconds.every((v) => (v - GameConfig.cameraTime).abs() < 1e-7),
    'catch input lock duration changed',
  );
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'runtime': Platform.version,
      'os': Platform.operatingSystem,
      'processors': Platform.numberOfProcessors,
      'mode': 'Dart VM JIT, 200 warmup + 1000 measured successful captures',
      'capture_tick': statistics(captureTicks),
      'other_flying_tick': statistics(flyingTicks),
      'catch_frame_60hz': statistics(settlingFrames),
      'idle_frame_60hz': statistics(idleTicks),
      'input_lock_ms': {
        'min': inputLockSeconds.reduce((a, b) => a < b ? a : b) * 1000,
        'max': inputLockSeconds.reduce((a, b) => a > b ? a : b) * 1000,
        'ball_settle_config': GameConfig.catchSettleTime * 1000,
        'camera_config': GameConfig.cameraTime * 1000,
      },
      'wall_ms_including_warmup': fullRun.elapsedMicroseconds / 1000,
    }),
  );
}
