import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/game_feedback.dart';

class FakeAudioPool extends Fake implements AudioPool {
  int starts = 0;
  int stops = 0;
  int disposals = 0;
  bool failPlayback = false;

  @override
  Future<StopFunction> start({double volume = 1}) async {
    if (failPlayback) throw StateError('audio device unavailable');
    starts++;
    return () async {
      stops++;
    };
  }

  @override
  Future<void> dispose() async {
    disposals++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final haptics = <String>[];

  setUp(() {
    haptics.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String? ?? 'vibrate');
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test(
    'unloaded landing never initializes audio inside the landing callback',
    () async {
      var creations = 0;
      final feedback = GameFeedback(
        poolFactory: (_) async {
          creations++;
          return FakeAudioPool();
        },
      );
      await feedback.playLanding(scored: true, perfect: true);
      expect(creations, 0);
      expect(haptics, ['HapticFeedbackType.heavyImpact']);
      await feedback.dispose();
    },
  );

  test('every kind of landing and the portal have their own sound', () async {
    final pools = <String, FakeAudioPool>{};
    final feedback = GameFeedback(
      poolFactory: (sound) async => pools[sound] = FakeAudioPool(),
    );
    await feedback.load();
    expect(
      pools.keys,
      unorderedEquals(['land.wav', 'coin.wav', 'perfect.wav', 'warp.wav']),
    );
    await feedback.playLanding(scored: true, perfect: true);
    await feedback.playLanding(scored: true, perfect: false);
    await feedback.playLanding(scored: false, perfect: false);
    await feedback.playPortal();
    expect(pools.values.map((p) => p.starts), everyElement(1));
    expect(haptics, [
      'HapticFeedbackType.heavyImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.lightImpact',
      'vibrate',
    ]);
    await feedback.dispose();
  });

  testWidgets(
    '100 landings reuse loaded pools and return low latency players',
    (tester) async {
      final pools = <String, FakeAudioPool>{};
      var creations = 0;
      final feedback = GameFeedback(
        vibrationEnabled: false,
        poolFactory: (sound) async {
          creations++;
          return pools[sound] = FakeAudioPool();
        },
      );
      await feedback.load();
      for (var i = 0; i < 100; i++) {
        await feedback.playLanding(scored: true, perfect: i.isEven);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(creations, 4);
      for (final sound in ['perfect.wav', 'coin.wav']) {
        expect(pools[sound]!.starts, 50);
        expect(pools[sound]!.stops, 50);
      }
      expect(pools['land.wav']!.starts, 0);
      await feedback.dispose();
    },
  );

  testWidgets('overlapping sounds cannot exhaust preloaded players', (
    tester,
  ) async {
    final pools = <String, FakeAudioPool>{};
    final feedback = GameFeedback(
      vibrationEnabled: false,
      poolFactory: (sound) async => pools[sound] = FakeAudioPool(),
    );
    await feedback.load();
    await Future.wait(
      List.generate(
        20,
        (_) => feedback.playLanding(scored: true, perfect: true),
      ),
    );
    expect(pools['perfect.wav']!.starts, 2);
    await tester.pump(const Duration(milliseconds: 550));
    expect(pools['perfect.wav']!.stops, 2);
    await feedback.playLanding(scored: true, perfect: true);
    expect(pools['perfect.wav']!.starts, 3);
    await feedback.dispose();
  });

  test('sound and vibration switches take effect independently', () async {
    var creations = 0;
    final pools = <String, FakeAudioPool>{};
    final feedback = GameFeedback(
      soundEnabled: false,
      vibrationEnabled: false,
      poolFactory: (sound) async {
        creations++;
        return pools[sound] = FakeAudioPool();
      },
    );
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(creations, 0);
    expect(haptics, isEmpty);
    feedback.vibrationEnabled = true;
    await feedback.playLanding(scored: true, perfect: false);
    expect(creations, 0);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    feedback.soundEnabled = true;
    feedback.vibrationEnabled = false;
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(pools['perfect.wav']!.starts, 1);
    feedback.soundEnabled = false;
    await feedback.playLanding(scored: true, perfect: true);
    expect(pools['perfect.wav']!.starts, 1);
    expect(haptics, hasLength(1));
    await feedback.dispose();
  });

  test('slow haptic channel does not delay sound', () async {
    final hapticCompletion = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (_) => hapticCompletion.future,
        );
    final pool = FakeAudioPool();
    final feedback = GameFeedback(poolFactory: (_) async => pool);
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(pool.starts, 1);
    hapticCompletion.complete();
    await feedback.dispose();
  });

  test('missing haptics do not stop the sound or escape as an error', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async {
          throw PlatformException(code: 'unavailable');
        });
    final pool = FakeAudioPool();
    final feedback = GameFeedback(poolFactory: (_) async => pool);
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(pool.starts, 1);
    await feedback.dispose();
  });

  test('failed loading retries only on explicit menu preload', () async {
    var attempts = 0;
    final pool = FakeAudioPool();
    final feedback = GameFeedback(
      vibrationEnabled: false,
      poolFactory: (sound) async {
        if (sound == 'perfect.wav' && attempts++ == 0) {
          throw StateError('temporary load failure');
        }
        return pool;
      },
    );
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(attempts, 1);
    expect(pool.starts, 0);
    await feedback.load();
    await feedback.playLanding(scored: true, perfect: true);
    expect(attempts, 2);
    expect(pool.starts, 1);
    await feedback.dispose();
  });

  test(
    'playback failure never creates a new player on the next landing',
    () async {
      final broken = FakeAudioPool()..failPlayback = true;
      final healthy = FakeAudioPool();
      var perfectLoads = 0;
      final feedback = GameFeedback(
        vibrationEnabled: false,
        poolFactory: (sound) async {
          if (sound == 'perfect.wav') {
            return perfectLoads++ == 0 ? broken : healthy;
          }
          return FakeAudioPool();
        },
      );
      await feedback.load();
      await feedback.playLanding(scored: true, perfect: true);
      await feedback.playLanding(scored: true, perfect: true);
      expect(broken.disposals, 1);
      expect(perfectLoads, 1);
      await feedback.load();
      await feedback.playLanding(scored: true, perfect: true);
      expect(perfectLoads, 2);
      expect(healthy.starts, 1);
      await feedback.dispose();
    },
  );

  testWidgets('dispose cancels recycling timers and releases only its pools', (
    tester,
  ) async {
    final pools = <FakeAudioPool>[];
    final feedback = GameFeedback(
      poolFactory: (_) async {
        final pool = FakeAudioPool();
        pools.add(pool);
        return pool;
      },
    );
    await Future.wait([feedback.load(), feedback.load()]);
    expect(pools, hasLength(4));
    await feedback.playLanding(scored: true, perfect: true);
    await feedback.dispose();
    await tester.pump(const Duration(seconds: 1));
    await feedback.dispose();
    expect(pools.map((pool) => pool.disposals), everyElement(1));
    expect(pools.map((pool) => pool.stops), everyElement(0));
  });

  test(
    'dispose during load releases the late pool without loading more',
    () async {
      final pending = Completer<AudioPool>();
      final pool = FakeAudioPool();
      var creations = 0;
      final feedback = GameFeedback(
        poolFactory: (_) {
          creations++;
          return pending.future;
        },
      );
      final loading = feedback.load();
      final disposal = feedback.dispose();
      pending.complete(pool);
      await Future.wait([loading, disposal]);
      expect(creations, 1);
      expect(pool.disposals, 1);
      await feedback.playLanding(scored: false, perfect: false);
      expect(pool.starts, 0);
      expect(haptics, isEmpty);
    },
  );
}
