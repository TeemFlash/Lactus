import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:hoop_flick/data/app_language.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/data/challenges.dart';
import 'package:hoop_flick/data/customization_catalog.dart';
import 'package:hoop_flick/game_core/worlds.dart';
import 'package:hoop_flick/ui/game_menu.dart';
import 'package:hoop_flick/ui/menu_theme.dart';

Widget _menu({
  required PlayerProfile profile,
  MenuPage page = MenuPage.home,
  int score = 0,
  double textScale = 1,
  ValueChanged<MenuPage>? onPage,
  ValueChanged<String>? onChallenge,
  VoidCallback? onPlay,
  VoidCallback? onResume,
  VoidCallback? onRestart,
  VoidCallback? onPickPhoto,
  WorldMenuTheme theme = WorldMenuTheme.classic,
}) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: GameMenu(
          page: page,
          profile: profile,
          score: score,
          onPlay: onPlay ?? () {},
          onResume: onResume ?? () {},
          onHome: () {},
          onBack: () {},
          onPickPhoto: onPickPhoto ?? () {},
          onPage: onPage ?? (_) {},
          onChallenge: onChallenge ?? (_) {},
          onRestart: onRestart,
          theme: theme,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('pause and settings take the look of the world', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    for (final world in WorldId.values) {
      final theme = WorldMenuTheme.of(world);
      for (final page in [MenuPage.pause, MenuPage.settings]) {
        await tester.pumpWidget(
          _menu(profile: profile, page: page, score: 3, theme: theme),
        );
        final sheet = tester.widget<Material>(
          find.byKey(Key('menu-${page.name}')),
        );
        expect(
          sheet.color!.withValues(alpha: 1),
          theme.background,
          reason: '${world.name} ${page.name}',
        );
        expect(
          find.descendant(
            of: find.byKey(Key('menu-${page.name}')),
            matching: find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is MenuScenery,
            ),
          ),
          findsOneWidget,
        );
      }
      await tester.pumpWidget(
        _menu(profile: profile, page: MenuPage.pause, theme: theme),
      );
      final resume = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(const Key('resume-game')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(resume.color, theme.primary, reason: world.name);
    }
    // The start screen keeps its own look in every world.
    await tester.pumpWidget(
      _menu(profile: profile, theme: WorldMenuTheme.moon),
    );
    final tile = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(const Key('open-backgrounds')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(tile.color, const Color(0xFF12AFEC));
  });

  testWidgets('home exposes actual menu actions and starts play', (
    tester,
  ) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    final opened = <MenuPage>[];
    var started = false;
    await tester.pumpWidget(
      _menu(profile: profile, onPage: opened.add, onPlay: () => started = true),
    );
    for (final key in [
      'open-settings',
      'open-records',
      'open-balls',
      'open-challenges',
      'open-backgrounds',
    ]) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
    }
    expect(opened, [
      MenuPage.settings,
      MenuPage.records,
      MenuPage.balls,
      MenuPage.challenges,
      MenuPage.backgrounds,
    ]);
    expect(started, isFalse);
    expect(find.byKey(const Key('start-game')), findsNothing);
    // One familiar instruction replaces a play button.
    expect(find.text('НАЖМИ, ЧТОБЫ ИГРАТЬ'), findsOneWidget);
    await tester.tapAt(const Offset(20, 160));
    expect(started, isTrue);
    expect(find.text('LACTUS'), findsNWidgets(2));
    expect(find.text('HOOP'), findsNothing);
    expect(find.textContaining('Потяни.'), findsNothing);
    final backgroundButton = find.byKey(const Key('open-backgrounds'));
    final coloredTile = tester.widget<Material>(
      find
          .ancestor(of: backgroundButton, matching: find.byType(Material))
          .first,
    );
    expect(coloredTile.color, const Color(0xFF12AFEC));
    expect(
      find.descendant(
        of: backgroundButton,
        matching: find.byIcon(Icons.wallpaper_rounded),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('SHOP'), findsNothing);
  });

  testWidgets(
    'empty space starts play without a play button at all text sizes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      for (final size in [const Size(360, 640), const Size(360, 800)]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = size;
          var starts = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            _menu(profile: profile, textScale: scale, onPlay: () => starts++),
          );
          expect(find.byKey(const Key('start-game')), findsNothing);
          expect(find.text('ИГРАТЬ'), findsNothing);
          await tester.tapAt(const Offset(20, 160));
          expect(starts, 1);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('pause shows current score and only requested destinations', (
    tester,
  ) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await profile.recordScore(41);
    var resumed = false;
    var restarted = false;
    await tester.pumpWidget(
      _menu(
        profile: profile,
        page: MenuPage.pause,
        score: 27,
        onResume: () => resumed = true,
        onRestart: () => restarted = true,
      ),
    );
    expect(find.text('СЧЁТ  27'), findsOneWidget);
    expect(find.text('РЕКОРД  41'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('restart-game')));
    await tester.tap(find.byKey(const Key('restart-game')));
    expect(restarted, isTrue);
    // Resume is the biggest control on the page.
    final resume = tester.getSize(find.byKey(const Key('resume-game')));
    final home = tester.getSize(find.byKey(const Key('go-home')));
    expect(resume.height, greaterThan(home.height));
    for (final key in [
      'open-settings',
      'go-home',
      'open-balls',
      'open-records',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget);
    }
    expect(find.byKey(const Key('open-backgrounds')), findsNothing);
    expect(find.byKey(const Key('open-challenges')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('resume-game')));
    await tester.tap(find.byKey(const Key('resume-game')));
    expect(resumed, isTrue);
  });

  testWidgets('ball selection and settings update the profile', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.balls));
    final style = ballStyles.last;
    expect(find.text(style.power), findsOneWidget);
    // It opens with its world.
    expect(find.byKey(Key('ball-lock-${style.id}')), findsOneWidget);
    await tester.ensureVisible(find.byKey(Key('ball-${style.id}')));
    await tester.tap(find.byKey(Key('ball-${style.id}')));
    expect(profile.selectedBall, 'classic');
    await profile.passWorld(style.world!);
    await tester.pump();
    expect(find.byKey(Key('ball-lock-${style.id}')), findsNothing);
    await tester.ensureVisible(find.byKey(Key('ball-${style.id}')));
    await tester.tap(find.byKey(Key('ball-${style.id}')));
    await tester.pump();
    expect(profile.selectedBall, style.id);

    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.settings));
    await tester.tap(find.byKey(const Key('sound-switch')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('vibration-switch')));
    await tester.pump();
    expect(profile.soundEnabled, isFalse);
    expect(profile.vibrationEnabled, isFalse);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('sound-switch')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('vibration-switch')))
          .value,
      isFalse,
    );
    expect(find.byType(Switch), findsNWidgets(2));
    expect(find.textContaining('Короткий отклик'), findsNothing);
    expect(find.textContaining('звучат по-разному'), findsNothing);
  });

  testWidgets('English background tile remains one line on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await profile.setLanguage(AppLanguage.en);
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(_menu(profile: profile, textScale: scale));
      final text = find.text('BACKGROUND');
      final paragraph = tester.renderObject<RenderParagraph>(text);
      expect(
        paragraph.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 10),
        ),
        hasLength(1),
      );
      final tileBounds = tester.getRect(
        find.byKey(const Key('open-backgrounds')),
      );
      final textBounds = tester.getRect(text);
      expect(tileBounds.contains(textBounds.topLeft), isTrue);
      expect(tileBounds.contains(textBounds.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'language selection translates the settings and menu immediately',
    (tester) async {
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      await tester.pumpWidget(_menu(profile: profile, page: MenuPage.settings));
      expect(find.text('Язык'), findsOneWidget);
      await tester.tap(find.byKey(const Key('language-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(profile.language, AppLanguage.en);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Vibration'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Звуки'), findsNothing);

      await tester.pumpWidget(_menu(profile: profile));
      expect(find.text('BALL'), findsOneWidget);
      expect(find.text('CHALLENGES'), findsOneWidget);
      expect(find.text('BACKGROUND'), findsOneWidget);
      expect(find.byKey(const Key('start-game')), findsNothing);
      await tester.pumpWidget(_menu(profile: profile, page: MenuPage.balls));
      expect(find.text('CLASSIC'), findsOneWidget);
      expect(find.text('SNAKESKIN'), findsOneWidget);
      await tester.pumpWidget(
        _menu(profile: profile, page: MenuPage.backgrounds),
      );
      expect(find.text('NIGHT COURT'), findsOneWidget);
      expect(find.text('FROM GALLERY'), findsOneWidget);
      await tester.pumpWidget(
        _menu(profile: profile, page: MenuPage.pause, score: 27),
      );
      expect(find.text('SCORE  27'), findsOneWidget);
      expect(find.text('PAUSED'), findsOneWidget);
      expect(find.text('RESUME'), findsOneWidget);

      await tester.pumpWidget(_menu(profile: profile, page: MenuPage.settings));
      await tester.tap(find.byKey(const Key('language-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Русский').last);
      await tester.pumpAndSettle();
      expect(profile.language, AppLanguage.ru);
      expect(find.text('Настройки'), findsOneWidget);
      expect(find.text('Звуки'), findsOneWidget);
    },
  );

  testWidgets('gallery and challenge actions reach their callbacks', (
    tester,
  ) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    var pickedPhoto = false;
    await tester.pumpWidget(
      _menu(
        profile: profile,
        page: MenuPage.backgrounds,
        onPickPhoto: () => pickedPhoto = true,
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('background-night')));
    await tester.tap(find.byKey(const Key('background-night')));
    await tester.pump();
    expect(profile.selectedBackground, 'night');
    await tester.ensureVisible(find.byKey(const Key('gallery-background')));
    await tester.tap(find.byKey(const Key('gallery-background')));
    expect(pickedPhoto, isTrue);

    final challenges = <String>[];
    await tester.pumpWidget(
      _menu(
        profile: profile,
        page: MenuPage.challenges,
        onChallenge: challenges.add,
      ),
    );
    for (final id in nbaChallenges.map((challenge) => challenge.id)) {
      await tester.ensureVisible(find.byKey(Key('challenge-$id')));
      await tester.tap(find.byKey(Key('challenge-$id')));
    }
    expect(challenges, nbaChallenges.map((challenge) => challenge.id).toList());
    expect(challenges.length, 6);
  });

  testWidgets('records show empty state and real saved scores', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.records));
    expect(find.text('Первый рекорд впереди'), findsOneWidget);
    await profile.recordScore(4);
    await profile.recordScore(15);
    await tester.pump();
    expect(find.text('Первый рекорд впереди'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('record-0'))).data, '15');
    expect(tester.widget<Text>(find.byKey(const Key('record-1'))).data, '4');
  });

  testWidgets('challenge result shows score and invokes both actions', (
    tester,
  ) async {
    var retried = false;
    var wentHome = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ChallengeResultPanel(
          definition: nbaChallenges.first,
          success: true,
          score: 24,
          onRetry: () => retried = true,
          onHome: () => wentHome = true,
        ),
      ),
    );
    expect(find.text('ПРОЙДЕНО!'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('challenge-result-score'))).data,
      '24',
    );
    await tester.ensureVisible(find.byKey(const Key('challenge-retry')));
    await tester.tap(find.byKey(const Key('challenge-retry')));
    await tester.ensureVisible(find.byKey(const Key('challenge-home')));
    await tester.tap(find.byKey(const Key('challenge-home')));
    expect(retried, isTrue);
    expect(wentHome, isTrue);
  });

  testWidgets('challenge cards and result use the selected language', (
    tester,
  ) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await profile.setLanguage(AppLanguage.en);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.challenges));
    for (final definition in nbaChallenges) {
      expect(
        find.text(definition.playerNameFor(AppLanguage.en).toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(definition.titleFor(AppLanguage.en).toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(definition.descriptionFor(AppLanguage.en)),
        findsOneWidget,
      );
    }
    expect(find.text('ACCEPT CHALLENGE'), findsNWidgets(6));
    await tester.pumpWidget(
      MaterialApp(
        home: ChallengeResultPanel(
          definition: nbaChallenges.first,
          language: AppLanguage.en,
          success: true,
          score: 24,
          onRetry: () {},
          onHome: () {},
        ),
      ),
    );
    expect(find.text('COMPLETED!'), findsOneWidget);
    expect(find.text('POINTS'), findsOneWidget);
    expect(find.text('RETRY'), findsOneWidget);
    expect(find.text('MAIN MENU'), findsOneWidget);
  });

  testWidgets('challenge failure fits double text and explains timeout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: ChallengeResultPanel(
            definition: nbaChallenges.first,
            success: false,
            failureReason: 'Время вышло',
            score: 12,
            onRetry: () {},
            onHome: () {},
          ),
        ),
      ),
    );
    expect(find.text('Время вышло'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('challenge-home')));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'every page scrolls without overflow at 360x640 and double text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      await profile.recordScore(1234);
      for (final language in AppLanguage.values) {
        await profile.setLanguage(language);
        for (final page in MenuPage.values) {
          await tester.pumpWidget(
            _menu(profile: profile, page: page, score: 1234, textScale: 2),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: page.name);
          expect(find.byKey(Key('menu-${page.name}')), findsOneWidget);
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -500),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: '${page.name} after scroll',
          );
        }
      }
    },
  );
}
