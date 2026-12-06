import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('palette uses the exact comic values', () {
    expect(ComicColors.paper, const Color(0xFFF4EBD6));
    expect(ComicColors.red, const Color(0xFFE8322A));
    expect(ComicColors.cyan, const Color(0xFF22E6FF));
  });

  test('text styles map to the bundled font families', () {
    expect(ComicText.display(40).fontFamily, 'Bangers');
    expect(ComicText.marker(20).fontFamily, 'PermanentMarker');
    expect(ComicText.pixel(10).fontFamily, 'PressStart2P');
    expect(ComicText.label(14).fontFamily, 'Rubik');
    expect(ComicText.label(14).fontWeight, FontWeight.w800);
  });

  test('all four fonts are bundled in the font manifest', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    final assets = {
      for (final entry in manifest.cast<Map<String, dynamic>>())
        entry['family'] as String: [
          for (final font in entry['fonts'] as List<dynamic>)
            (font as Map<String, dynamic>)['asset'] as String,
        ],
    };
    expect(assets['Bangers'], contains('assets/fonts/Bangers-Regular.ttf'));
    expect(
      assets['PermanentMarker'],
      contains('assets/fonts/PermanentMarker-Regular.ttf'),
    );
    expect(
      assets['PressStart2P'],
      contains('assets/fonts/PressStart2P-Regular.ttf'),
    );
    expect(assets['Rubik'], contains('assets/fonts/Rubik-Variable.ttf'));
  });

  group('comicCalm', () {
    Future<bool> calm(
      WidgetTester tester, {
      required bool profileCalm,
      required bool disableAnimations,
    }) async {
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      await profile.setCalmEffects(profileCalm);
      late bool result;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Builder(
            builder: (context) {
              result = comicCalm(context, profile);
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    testWidgets('system disable-animations makes it calm', (tester) async {
      expect(
        await calm(tester, profileCalm: false, disableAnimations: true),
        isTrue,
      );
    });

    testWidgets('profile calm effects make it calm', (tester) async {
      expect(
        await calm(tester, profileCalm: true, disableAnimations: false),
        isTrue,
      );
    });

    testWidgets('neither setting means not calm', (tester) async {
      expect(
        await calm(tester, profileCalm: false, disableAnimations: false),
        isFalse,
      );
    });
  });
}
