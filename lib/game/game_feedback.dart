import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class GameFeedback {
  GameFeedback({
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    Future<AudioPool> Function(String sound)? poolFactory,
  }) : _poolFactory = poolFactory ?? _createPool;

  bool soundEnabled;
  bool vibrationEnabled;
  final Future<AudioPool> Function(String sound) _poolFactory;
  final Map<String, AudioPool> _pools = {};
  final Map<String, int> _playing = {};
  final Map<StopFunction, Timer> _releases = {};
  Future<void>? _loading;
  bool _disposed = false;

  static const _durations = {
    'land.wav': Duration(milliseconds: 150),
    'coin.wav': Duration(milliseconds: 260),
    'perfect.wav': Duration(milliseconds: 380),
    'warp.wav': Duration(milliseconds: 750),
  };
  static const _playersPerSound = 2;

  static Future<AudioPool> _createPool(String sound) => AudioPool.create(
    source: AssetSource(sound),
    audioCache: FlameAudio.audioCache,
    minPlayers: _playersPerSound,
    maxPlayers: _playersPerSound,
    playerMode: PlayerMode.lowLatency,
    audioContext: AudioContextConfig(
      focus: AudioContextConfigFocus.mixWithOthers,
    ).build(),
  );

  /// Called while a menu is visible, never from the scoring callback.
  Future<void> load() {
    if (_disposed || !soundEnabled) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    for (final sound in _durations.keys) {
      if (_disposed || !soundEnabled) break;
      if (_pools.containsKey(sound)) continue;
      try {
        final pool = await _poolFactory(sound);
        if (_disposed) {
          await _disposePool(pool);
        } else {
          _pools[sound] = pool;
        }
      } catch (error) {
        debugPrint('HoopFlick audio load ($sound): $error');
      }
    }
  }

  /// The ball touched down: a soft thud, a coin for a new island, and a
  /// bright arpeggio when it landed in the middle.
  Future<void> playLanding({
    required bool scored,
    required bool perfect,
  }) async {
    if (_disposed) return;
    if (vibrationEnabled) unawaited(_vibrate(scored: scored, perfect: perfect));
    if (!soundEnabled) return;
    await _play(
      perfect ? 'perfect.wav' : (scored ? 'coin.wav' : 'land.wav'),
      volume: scored ? 0.85 : 0.6,
    );
  }

  /// The ball was swallowed by a portal: a rising whoosh and a long buzz.
  Future<void> playPortal() async {
    if (_disposed) return;
    if (vibrationEnabled) {
      try {
        await HapticFeedback.vibrate();
      } catch (error) {
        debugPrint('HoopFlick haptic feedback: $error');
      }
    }
    if (soundEnabled) await _play('warp.wav', volume: 0.8);
  }

  /// The power of the ball came into play: a quiet, quick chime.
  Future<void> playPower() async {
    if (_disposed) return;
    if (vibrationEnabled) unawaited(_vibrate(scored: true, perfect: false));
    if (soundEnabled) await _play('coin.wav', volume: 0.5);
  }

  Future<void> _play(String sound, {required double volume}) async {
    final pool = _pools[sound];
    final playing = _playing[sound] ?? 0;
    // An unready or busy effect is skipped instead of allocating during a frame.
    if (pool == null || playing >= _playersPerSound) return;
    _playing[sound] = playing + 1;
    try {
      final stop = await pool.start(volume: volume);
      if (_disposed) {
        await stop();
        return;
      }
      // SoundPool has no completion event; return its player explicitly.
      _releases[stop] = Timer(_durations[sound]!, () {
        _releases.remove(stop);
        unawaited(_release(sound, pool, stop));
      });
    } catch (error) {
      _playing[sound] = (_playing[sound] ?? 1) - 1;
      if (identical(_pools[sound], pool)) {
        _pools.remove(sound);
        await _disposePool(pool);
      }
      debugPrint('HoopFlick audio playback ($sound): $error');
    }
  }

  Future<void> _vibrate({required bool scored, required bool perfect}) async {
    try {
      if (perfect) {
        await HapticFeedback.heavyImpact();
      } else if (scored) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
    } catch (error) {
      debugPrint('HoopFlick haptic feedback: $error');
    }
  }

  Future<void> _release(String sound, AudioPool pool, StopFunction stop) async {
    try {
      await stop();
    } catch (error) {
      if (identical(_pools[sound], pool)) {
        _pools.remove(sound);
        await _disposePool(pool);
      }
      debugPrint('HoopFlick audio stop: $error');
    } finally {
      _playing[sound] = (_playing[sound] ?? 1) - 1;
    }
  }

  Future<void> _disposePool(AudioPool pool) async {
    try {
      await pool.dispose();
    } catch (error) {
      debugPrint('HoopFlick audio disposal: $error');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final timer in _releases.values) {
      timer.cancel();
    }
    _releases.clear();
    await _loading;
    final pools = _pools.values.toList();
    _pools.clear();
    for (final pool in pools) {
      await _disposePool(pool);
    }
  }
}
