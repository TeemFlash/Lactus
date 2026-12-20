import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/customization_catalog.dart';
import 'package:hoop_flick/data/app_language.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'default profile works without storage and notifies about selections',
    () async {
      final profile = PlayerProfile();
      var changes = 0;
      profile.addListener(() => changes++);
      expect(profile.language, AppLanguage.ru);
      expect(profile.bestScore, 0);
      expect(profile.highScores, isEmpty);
      expect(profile.selectedBall, 'classic');
      expect(profile.selectedBackground, 'islands');
      expect(profile.photoPath, isNull);
      expect(profile.soundEnabled, isTrue);
      expect(profile.vibrationEnabled, isTrue);

      await profile.selectBall('ice');
      await profile.selectBackground('court');
      await profile.setSoundEnabled(false);
      await profile.setVibrationEnabled(false);
      expect(profile.selectedBall, 'ice');
      expect(profile.selectedBackground, 'court');
      expect(profile.soundEnabled, isFalse);
      expect(profile.vibrationEnabled, isFalse);
      expect(changes, 4);
    },
  );

  test('selections, photo, settings and scores survive a reload', () async {
    final profile = await PlayerProfile.load();
    await profile.selectBall('airless');
    await profile.setPhoto('/app/documents/backgrounds/photo/background');
    await profile.setSoundEnabled(false);
    await profile.setVibrationEnabled(false);
    await profile.setLanguage(AppLanguage.en);
    await profile.recordScore(8);
    await profile.recordScore(20);
    await profile.recordScore(12);

    final restored = await PlayerProfile.load();
    expect(restored.language, AppLanguage.en);
    expect(restored.selectedBall, 'airless');
    expect(restored.selectedBackground, 'photo');
    expect(restored.photoPath, '/app/documents/backgrounds/photo/background');
    expect(restored.soundEnabled, isFalse);
    expect(restored.vibrationEnabled, isFalse);
    expect(restored.bestScore, 20);
    expect(restored.highScores, [20, 12, 8]);

    await restored.selectBackground('night');
    await restored.selectBackground('photo');
    expect(restored.photoPath, profile.photoPath);
  });

  test(
    'an old save on the light court opens on the islands sky once',
    () async {
      SharedPreferences.setMockInitialValues({
        'hoopflick.profile': jsonEncode({
          'version': 1,
          'selectedBackground': 'plain',
        }),
      });
      final old = await PlayerProfile.load();
      expect(old.selectedBackground, 'islands');
      // Picking the light court again is remembered after that.
      await old.selectBackground('plain');
      final restored = await PlayerProfile.load();
      expect(restored.selectedBackground, 'plain');
      // Any other old choice is kept as it was.
      SharedPreferences.setMockInitialValues({
        'hoopflick.profile': jsonEncode({
          'version': 1,
          'selectedBackground': 'night',
        }),
      });
      expect((await PlayerProfile.load()).selectedBackground, 'night');
    },
  );

  test(
    'local leaderboard keeps the top ten positive rounds including ties',
    () async {
      final profile = PlayerProfile();
      for (final score in [-1, 0, 4, 9, 1, 11, 8, 12, 7, 3, 2, 10, 6, 5, 12]) {
        await profile.recordScore(score);
      }
      expect(profile.bestScore, 12);
      expect(profile.highScores, [12, 12, 11, 10, 9, 8, 7, 6, 5, 4]);
      expect(() => profile.highScores.add(999), throwsUnsupportedError);
    },
  );

  test(
    'bad JSON, wrong storage types and future versions use defaults',
    () async {
      for (final value in <Object>[
        '{broken',
        77,
        '[]',
        'null',
        jsonEncode({'version': 2, 'bestScore': 99}),
      ]) {
        SharedPreferences.setMockInitialValues({'hoopflick.profile': value});
        final profile = await PlayerProfile.load();
        expect(profile.bestScore, 0);
        expect(profile.highScores, isEmpty);
        expect(profile.selectedBall, 'classic');
        expect(profile.soundEnabled, isTrue);
        expect(
          (await SharedPreferences.getInstance()).get('hoopflick.profile'),
          value,
        );
      }
    },
  );

  test(
    'damaged fields are sanitized independently and scores are reconciled',
    () async {
      SharedPreferences.setMockInitialValues({
        'hoopflick.profile': jsonEncode({
          'version': 1,
          'bestScore': -9,
          'highScores': [2, -3, 0, '55', null, 10, 1.5, 7],
          'selectedBall': 'missing',
          'selectedBackground': 'photo',
          'photoPath': 'relative/path',
          'soundEnabled': 'false',
          'vibrationEnabled': false,
        }),
      });
      final profile = await PlayerProfile.load();
      expect(profile.bestScore, 10);
      expect(profile.highScores, [10, 7, 2]);
      expect(profile.selectedBall, 'classic');
      expect(profile.selectedBackground, 'islands');
      expect(profile.photoPath, isNull);
      expect(profile.soundEnabled, isTrue);
      expect(profile.vibrationEnabled, isFalse);
    },
  );

  test(
    'invalid selections do not replace the existing customization',
    () async {
      final profile = PlayerProfile();
      await expectLater(profile.selectBall('unknown'), throwsArgumentError);
      await expectLater(profile.selectBackground('photo'), throwsArgumentError);
      await expectLater(
        profile.selectBackground('unknown'),
        throwsArgumentError,
      );
      await expectLater(profile.setPhoto(''), throwsArgumentError);
      await expectLater(profile.setPhoto('relative'), throwsArgumentError);
      await expectLater(profile.setPhoto('/'), throwsArgumentError);
      await profile.setPhoto('/app/previous-photo');
      await expectLater(
        profile.setPhoto('/bad\u0000photo'),
        throwsArgumentError,
      );
      expect(profile.selectedBall, 'classic');
      expect(profile.selectedBackground, 'photo');
      expect(profile.photoPath, '/app/previous-photo');
    },
  );

  test(
    'higher stored best score is retained when recent rounds are lower',
    () async {
      SharedPreferences.setMockInitialValues({
        'hoopflick.profile': jsonEncode({
          'version': 1,
          'bestScore': 100,
          'highScores': [3, 8],
        }),
      });
      final profile = await PlayerProfile.load();
      await profile.recordScore(5);
      expect(profile.bestScore, 100);
      expect(profile.highScores, [8, 5, 3]);
    },
  );

  test(
    'old color selections migrate without losing scores or settings',
    () async {
      for (final entry in {
        'blue': 'ice',
        'pink': 'graffiti',
        'gold': 'snake',
        'coral': 'lava',
        'mint': 'airless',
        'violet': 'galaxy',
      }.entries) {
        SharedPreferences.setMockInitialValues({
          'hoopflick.profile': jsonEncode({
            'version': 1,
            'selectedBall': entry.key,
            'bestScore': 42,
            'highScores': [42, 8],
            'soundEnabled': false,
          }),
        });
        final profile = await PlayerProfile.load();
        expect(profile.selectedBall, entry.value);
        expect(profile.bestScore, 42);
        expect(profile.highScores, [42, 8]);
        expect(profile.soundEnabled, isFalse);
      }
    },
  );

  test(
    'missing or invalid language retains Russian and existing progress',
    () async {
      for (final value in [null, 'de', 42, true]) {
        SharedPreferences.setMockInitialValues({
          'hoopflick.profile': jsonEncode({
            'version': 1,
            'language': ?value,
            'bestScore': 42,
            'selectedBall': 'ice',
            'soundEnabled': false,
          }),
        });
        final profile = await PlayerProfile.load();
        expect(profile.language, AppLanguage.ru);
        expect(profile.bestScore, 42);
        expect(profile.selectedBall, 'ice');
        expect(profile.soundEnabled, isFalse);
        var changes = 0;
        profile.addListener(() => changes++);
        await profile.setLanguage(AppLanguage.en);
        await profile.setLanguage(AppLanguage.ru);
        expect(changes, 2);
        final restored = await PlayerProfile.load();
        expect(restored.language, AppLanguage.ru);
        expect(restored.bestScore, 42);
        profile.dispose();
        restored.dispose();
      }
    },
  );

  test('catalog ids are unique and every ball has its pixel sprites', () {
    expect(ballStyles.length, 10);
    expect(
      ballStyles.map((style) => style.id).toSet().length,
      ballStyles.length,
    );
    expect(ballStyles.first.id, 'classic');
    expect(ballStyles.first.sheet, 'assets/images/pixel_balls/classic.png');
    for (final style in ballStyles) {
      expect(File(style.sheet).existsSync(), isTrue, reason: style.sheet);
      expect(File(style.asset).existsSync(), isTrue, reason: style.asset);
      expect(File(style.wings).existsSync(), style.winged, reason: style.id);
    }
    // The new winged ball is the only one with wings.
    expect(ballStyles.where((style) => style.winged).map((style) => style.id), [
      'golden',
    ]);
    expect(
      backgroundStyles.map((style) => style.id).toSet().length,
      backgroundStyles.length,
    );
    // The painted islands sky comes first; the light court is still there.
    expect(backgroundStyles.first.id, 'islands');
    expect(backgroundStyles.first.asset, 'assets/worlds/home.jpg');
    expect(
      backgroundStyles.singleWhere((style) => style.id == 'plain').color,
      0xFFE8E8E8,
    );
  });
}
