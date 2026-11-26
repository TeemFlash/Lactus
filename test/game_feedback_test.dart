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
            haptics.add(call.arguments as String);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test(
    'unloaded basket never initializes audio inside the score callback',
    () async {
      var creations = 0;
      final feedback = GameFeedback(
        poolFactory: (_) async {
          creations++;
          return FakeAudioPool();
        },
      );
      await feedback.playBasket(perfect: true);
      expect(creations, 0);
      expect(haptics, ['HapticFeedbackType.heavyImpact']);
      await feedback.dispose();
    },
  );

  test('perfect and rim baskets use distinct preloaded recordings', () async {
    final pools = <String, FakeAudioPool>{};
    final feedback = GameFeedback(
      poolFactory: (sound) async => pools[sound] = FakeAudioPool(),
    );
    await feedback.load();
    await feedback.playBasket(perfect: true);
    await feedback.playBasket(perfect: false);
    expect(
      pools.keys,
      unorderedEquals(['swish_recorded.wav', 'rim_recorded.wav']),
    );
    expect(pools.values.map((p) => p.starts), everyElement(1));
    expect(haptics, [
      'HapticFeedbackType.heavyImpact',
      'HapticFeedbackType.mediumImpact',
    ]);
    await feedback.dispose();
  });

  testWidgets('100 baskets reuse loaded pools and return low latency players', (
    tester,
  ) async {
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
      await feedback.playBasket(perfect: i.isEven);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(creations, 2);
    expect(pools.values.map((p) => p.starts), everyElement(50));
    expect(pools.values.map((p) => p.stops), everyElement(50));
    await feedback.dispose();
  });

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
      List.generate(20, (_) => feedback.playBasket(perfect: true)),
    );
    expect(pools['swish_recorded.wav']!.starts, 2);
    await tester.pump(const Duration(milliseconds: 550));
    expect(pools['swish_recorded.wav']!.stops, 2);
    await feedback.playBasket(perfect: true);
    expect(pools['swish_recorded.wav']!.starts, 3);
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
    await feedback.playBasket(perfect: true);
    expect(creations, 0);
    expect(haptics, isEmpty);
    feedback.vibrationEnabled = true;
    await feedback.playBasket(perfect: false);
    expect(creations, 0);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    feedback.soundEnabled = true;
    feedback.vibrationEnabled = false;
    await feedback.load();
    await feedback.playBasket(perfect: true);
    expect(pools['swish_recorded.wav']!.starts, 1);
    feedback.soundEnabled = false;
    await feedback.playBasket(perfect: true);
    expect(pools['swish_recorded.wav']!.starts, 1);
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
    await feedback.playBasket(perfect: true);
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
    await feedback.playBasket(perfect: true);
    expect(pool.starts, 1);
    await feedback.dispose();
  });

  test('failed loading retries only on explicit menu preload', () async {
    var attempts = 0;
    final pool = FakeAudioPool();
    final feedback = GameFeedback(
      vibrationEnabled: false,
      poolFactory: (sound) async {
        if (sound == 'swish_recorded.wav' && attempts++ == 0) {
          throw StateError('temporary load failure');
        }
        return pool;
      },
    );
    await feedback.load();
    await feedback.playBasket(perfect: true);
    expect(attempts, 1);
    expect(pool.starts, 0);
    await feedback.load();
    await feedback.playBasket(perfect: true);
    expect(attempts, 2);
    expect(pool.starts, 1);
    await feedback.dispose();
  });

  test(
    'playback failure never creates a new player on the next basket',
    () async {
      final broken = FakeAudioPool()..failPlayback = true;
      final healthy = FakeAudioPool();
      var swishLoads = 0;
      final feedback = GameFeedback(
        vibrationEnabled: false,
        poolFactory: (sound) async {
          if (sound == 'swish_recorded.wav') {
            return swishLoads++ == 0 ? broken : healthy;
          }
          return FakeAudioPool();
        },
      );
      await feedback.load();
      await feedback.playBasket(perfect: true);
      await feedback.playBasket(perfect: true);
      expect(broken.disposals, 1);
      expect(swishLoads, 1);
      await feedback.load();
      await feedback.playBasket(perfect: true);
      expect(swishLoads, 2);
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
    expect(pools, hasLength(2));
    await feedback.playBasket(perfect: true);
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
      await feedback.playBasket(perfect: false);
      expect(pool.starts, 0);
      expect(haptics, isEmpty);
    },
  );
}
