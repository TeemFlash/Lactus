import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game_core/game_tuning.dart';
import '../game_core/worlds.dart';
import 'app_language.dart';
import 'customization_catalog.dart';

class PlayerProfile extends ChangeNotifier {
  PlayerProfile({this._preferences}) {
    final round = _preferences?.get(_roundKey);
    if (round is String) {
      try {
        final data = jsonDecode(round);
        if (data is Map<String, dynamic>) _savedRound = data;
      } on FormatException {
        // A damaged round is simply not offered.
      }
    }
    final raw = _preferences?.get(_storageKey);
    if (raw is! String) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic> || data['version'] != 1) return;
      final scores = data['highScores'];
      if (scores is List) {
        _highScores =
            scores.whereType<int>().where((score) => score > 0).toList()
              ..sort((a, b) => b.compareTo(a));
        _highScores = _highScores.take(10).toList();
      }
      final best = data['bestScore'];
      if (best is int && best > 0) _bestScore = best;
      if (_highScores.isNotEmpty && _highScores.first > _bestScore) {
        _bestScore = _highScores.first;
      }
      if (data['modeBest'] case final Map<String, dynamic> modes) {
        for (final MapEntry(:key, :value) in modes.entries) {
          if (value is int && value > 0) _modeBest[key] = value;
        }
      }
      final ball = switch (data['selectedBall']) {
        'coral' => 'lava',
        'gold' => 'snake',
        'mint' => 'airless',
        'blue' => 'ice',
        'violet' => 'galaxy',
        'pink' => 'graffiti',
        final id => id,
      };
      if (ballStyles.any((style) => style.id == ball)) {
        _selectedBall = ball as String;
      }
      if (data['passedWorlds'] case final List<dynamic> worlds) {
        final names = WorldId.values.asNameMap();
        _passedWorlds.addAll(
          worlds.map((name) => names[name]).whereType<WorldId>(),
        );
      }
      // The ball picked before balls had to be opened stays with the player.
      final kept = data.containsKey('passedWorlds')
          ? data['keptBall']
          : _selectedBall;
      if (kept is String) _keptBall = kept;
      _adminOpen = data['adminOpen'] == true;
      if (data['ballsByWorlds'] case final bool on) _ballsByWorlds = on;
      if (data['tuning'] case final Map<String, dynamic> tuning) {
        _tuning = GameTuning.fromJson(tuning);
      }
      final photo = data['photoPath'];
      if (photo is String && _validPhotoPath(photo)) _photoPath = photo;
      var background = data['selectedBackground'];
      // Before the islands, the light background was the default; saves from
      // then open on the new painted sky.
      if (background == 'plain' && data['islands'] != true) {
        background = 'islands';
      }
      if (backgroundStyles.any((style) => style.id == background) ||
          (background == 'photo' && _photoPath != null)) {
        _selectedBackground = background as String;
      }
      final sound = data['soundEnabled'];
      if (sound is bool) _soundEnabled = sound;
      if (data['language'] == 'en') _language = AppLanguage.en;
      final vibration = data['vibrationEnabled'];
      if (vibration is bool) _vibrationEnabled = vibration;
    } on FormatException {
      // A damaged save must not prevent the game from opening.
    }
  }

  static const _storageKey = 'hoopflick.profile';
  static const _roundKey = 'hoopflick.round';
  Map<String, Object?>? _savedRound;

  /// The classic round the player left without finishing it, to carry on
  /// the next time the game opens; null when there is none.
  Map<String, Object?>? get savedRound => _savedRound;

  /// Keeps [round] (a game session snapshot) for next time, or forgets the
  /// saved round when null. Quiet: nothing on screen depends on it.
  Future<void> saveRound(Map<String, Object?>? round) async {
    _savedRound = round;
    final preferences = _preferences;
    if (preferences == null) return;
    if (round == null) {
      await preferences.remove(_roundKey);
    } else {
      await preferences.setString(_roundKey, jsonEncode(round));
    }
  }

  final SharedPreferences? _preferences;
  int _bestScore = 0;
  final _modeBest = <String, int>{};
  List<int> _highScores = [];
  String _selectedBall = 'classic';
  final _passedWorlds = <WorldId>{};
  String? _keptBall;
  bool _adminOpen = false;
  bool _ballsByWorlds = ballsOpenByWorlds;
  GameTuning _tuning = const GameTuning();
  String _selectedBackground = 'islands';
  String? _photoPath;
  AppLanguage _language = AppLanguage.ru;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  static Future<PlayerProfile> load() async =>
      PlayerProfile(preferences: await SharedPreferences.getInstance());

  int get bestScore => _bestScore;
  List<int> get highScores => List.unmodifiable(_highScores);
  String get selectedBall => _selectedBall;
  String get selectedBackground => _selectedBackground;
  String? get photoPath => _photoPath;
  AppLanguage get language => _language;
  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;

  /// Worlds the player has reached the end of.
  Set<WorldId> get passedWorlds => Set.unmodifiable(_passedWorlds);

  /// Whether the player may play with [ball].
  bool isOpen(BallStyle ball) =>
      _adminOpen ||
      !_ballsByWorlds ||
      ball.world == null ||
      ball.id == _keptBall ||
      _passedWorlds.contains(ball.world);

  Future<void> passWorld(WorldId world) async {
    if (_passedWorlds.add(world)) await _save();
  }

  /// Whether the password of the admin panel was given on this phone.
  bool get adminOpen => _adminOpen;

  Future<void> setAdminOpen(bool open) async {
    _adminOpen = open;
    await _keepOpenBall();
  }

  /// Whether balls are opened by passing worlds.
  bool get ballsByWorlds => _ballsByWorlds;

  Future<void> setBallsByWorlds(bool on) async {
    _ballsByWorlds = on;
    await _keepOpenBall();
  }

  Future<void> _keepOpenBall() async {
    final ball = ballStyles.firstWhere((ball) => ball.id == _selectedBall);
    if (!isOpen(ball)) _selectedBall = ballStyles.first.id;
    await _save();
  }

  /// The numbers of the game set in the admin panel. They are kept, but do
  /// not count, while the panel is locked.
  GameTuning get tuning => _adminOpen ? _tuning : const GameTuning();

  Future<void> setTuning(GameTuning tuning) async {
    _tuning = tuning;
    await _save();
  }

  Future<void> selectBall(String id) async {
    if (!ballStyles.any((style) => style.id == id)) {
      throw ArgumentError.value(id, 'id', 'Unknown ball');
    }
    _selectedBall = id;
    await _save();
  }

  Future<void> selectBackground(String id) async {
    if (!backgroundStyles.any((style) => style.id == id) &&
        !(id == 'photo' && _photoPath != null)) {
      throw ArgumentError.value(id, 'id', 'Unknown background');
    }
    _selectedBackground = id;
    await _save();
  }

  Future<void> setPhoto(String persistedPath) async {
    if (!_validPhotoPath(persistedPath)) {
      throw ArgumentError.value(persistedPath, 'persistedPath', 'Invalid path');
    }
    _photoPath = persistedPath;
    _selectedBackground = 'photo';
    await _save();
  }

  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
    await _save();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    await _save();
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    _vibrationEnabled = enabled;
    await _save();
  }

  Future<void> recordScore(int score) async {
    if (score <= 0) return;
    _highScores.add(score);
    _highScores.sort((a, b) => b.compareTo(a));
    _highScores = _highScores.take(10).toList();
    if (score > _bestScore) _bestScore = score;
    await _save();
  }

  /// The best score of a mode other than the journey, by its key.
  int modeBest(String mode) => _modeBest[mode] ?? 0;

  Future<void> recordModeScore(String mode, int score) async {
    if (score <= modeBest(mode)) return;
    _modeBest[mode] = score;
    await _save();
  }

  static bool _validPhotoPath(String path) =>
      path.startsWith('/') &&
      path.trim().length > 1 &&
      !path.contains('\u0000');

  Future<void> _save() async {
    notifyListeners();
    final preferences = _preferences;
    if (preferences == null) return;
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode({
        'version': 1,
        'islands': true,
        'bestScore': _bestScore,
        'highScores': _highScores,
        'modeBest': _modeBest,
        'selectedBall': _selectedBall,
        'passedWorlds': [for (final world in _passedWorlds) world.name],
        'keptBall': _keptBall,
        'adminOpen': _adminOpen,
        'ballsByWorlds': _ballsByWorlds,
        'tuning': _tuning.toJson(),
        'selectedBackground': _selectedBackground,
        'photoPath': _photoPath,
        'language': _language.name,
        'soundEnabled': _soundEnabled,
        'vibrationEnabled': _vibrationEnabled,
      }),
    );
    if (!saved) throw StateError('Could not save player profile');
  }
}
