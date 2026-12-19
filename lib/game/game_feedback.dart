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
    'swish_recorded.wav': Duration(milliseconds: 550),
    'rim_recorded.wav': Duration(milliseconds: 950),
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

  Future<void> playBasket({required bool perfect}) async {
    if (_disposed) return;
    if (vibrationEnabled) unawaited(_vibrate(perfect));
    if (!soundEnabled) return;
    final sound = perfect ? 'swish_recorded.wav' : 'rim_recorded.wav';
    final pool = _pools[sound];
    final playing = _playing[sound] ?? 0;
    // An unready or busy effect is skipped instead of allocating during a frame.
    if (pool == null || playing >= _playersPerSound) return;
    _playing[sound] = playing + 1;
    try {
      final stop = await pool.start(volume: 0.85);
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

  /// The ball was swallowed by a portal: one long buzz, no sound asset.
  Future<void> playPortal() async {
    if (_disposed || !vibrationEnabled) return;
    try {
      await HapticFeedback.vibrate();
    } catch (error) {
      debugPrint('HoopFlick haptic feedback: $error');
    }
  }

  Future<void> _vibrate(bool perfect) async {
    try {
      if (perfect) {
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.mediumImpact();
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
