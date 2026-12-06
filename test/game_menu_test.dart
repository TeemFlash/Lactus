import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/data/challenges.dart';
import 'package:hoop_flick/data/customization_catalog.dart';
import 'package:hoop_flick/ui/menu/menu_widgets.dart';
import 'package:hoop_flick/ui/comic/comic_switch.dart';
import 'package:hoop_flick/ui/game_menu.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

Widget _menu({
  required PlayerProfile profile,
  MenuPage page = MenuPage.home,
  int score = 0,
  double textScale = 1,
  ValueChanged<MenuPage>? onPage,
  ValueChanged<String>? onChallenge,
  VoidCallback? onPlay,
  VoidCallback? onResume,
  VoidCallback? onHome,
  VoidCallback? onPickPhoto,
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
          onHome: onHome ?? () {},
          onBack: () {},
          onPickPhoto: onPickPhoto ?? () {},
          onPage: onPage ?? (_) {},
          onChallenge: onChallenge ?? (_) {},
        ),
      ),
    ),
  ),
);

void main() {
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
    await tester.tapAt(const Offset(20, 160));
    expect(started, isTrue);
    expect(find.bySemanticsLabel('LACTUS'), findsOneWidget);
    expect(find.text('HOOP-VERSE 07'), findsOneWidget);
    expect(find.text('tap anywhere to play'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('HOOP'), findsNothing);
    expect(find.textContaining('Pull.'), findsNothing);
    final backgroundButton = find.byKey(const Key('open-backgrounds'));
    final backgroundPanel = tester.widget<ComicMenuButton>(backgroundButton);
    expect(backgroundPanel.color, ComicColors.yellow);
    expect(backgroundPanel.secondShadow, ComicColors.cyan);
    expect(
      tester.widget<ComicMenuButton>(find.byKey(const Key('open-balls'))).color,
      ComicColors.blue,
    );
    expect(
      tester
          .widget<ComicMenuButton>(find.byKey(const Key('open-challenges')))
          .color,
      ComicColors.red,
    );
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
          expect(find.text('PLAY'), findsNothing);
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
    var resumed = false;
    var wentHome = false;
    final opened = <MenuPage>[];
    await tester.pumpWidget(
      _menu(
        profile: profile,
        page: MenuPage.pause,
        score: 27,
        onResume: () => resumed = true,
        onHome: () => wentHome = true,
        onPage: opened.add,
      ),
    );
    expect(find.text('SCORE 27'), findsOneWidget);
    expect(find.byKey(const Key('pause-score')), findsOneWidget);
    expect(find.text('the multiverse can wait…'), findsOneWidget);
    for (final label in ['RESUME', 'MY BALL', 'SCORES', 'MAIN MENU']) {
      expect(find.text(label), findsOneWidget);
    }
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
    for (final key in ['open-balls', 'open-records', 'open-settings']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
    }
    expect(opened, [MenuPage.balls, MenuPage.records, MenuPage.settings]);
    await tester.ensureVisible(find.byKey(const Key('go-home')));
    await tester.tap(find.byKey(const Key('go-home')));
    expect(wentHome, isTrue);
  });

  testWidgets('ball selection and settings update the profile', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.balls));
    final style = ballStyles.last;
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
      tester.widget<ComicSwitch>(find.byKey(const Key('sound-switch'))).value,
      isFalse,
    );
    expect(
      tester
          .widget<ComicSwitch>(find.byKey(const Key('vibration-switch')))
          .value,
      isFalse,
    );
    expect(find.byType(ComicSwitch), findsNWidgets(3));
    expect(find.text('OFF'), findsNWidgets(3));
    await tester.tap(find.byKey(const Key('sound-switch')));
    await tester.pump();
    expect(profile.soundEnabled, isTrue);
    expect(find.text('ON'), findsOneWidget);
    expect(find.textContaining('Short feedback'), findsNothing);
    expect(find.textContaining('sound different'), findsNothing);
  });

  testWidgets('English background tile remains one line on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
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

  testWidgets('settings has no language selector and a calm effects switch', (
    tester,
  ) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.settings));
    expect(find.byKey(const Key('language-selector')), findsNothing);
    expect(find.text('CALM EFFECTS'), findsOneWidget);
    expect(find.text('Softer glitch and no screen flashes'), findsOneWidget);
    expect(find.byKey(const Key('photo-credits')), findsOneWidget);
    expect(find.text('LACTUS v2.0'), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byKey(const Key('calm-switch'))),
      matchesSemantics(
        label: 'Calm effects',
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
    expect(profile.calmEffects, isFalse);
    await tester.tap(find.byKey(const Key('calm-switch')));
    await tester.pumpAndSettle();
    expect(profile.calmEffects, isTrue);
    await tester.tap(find.byKey(const Key('calm-switch')));
    await tester.pumpAndSettle();
    expect(profile.calmEffects, isFalse);
  });

  for (final page in [MenuPage.home, MenuPage.pause, MenuPage.settings]) {
    testWidgets('${page.name} meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      await tester.pumpWidget(_menu(profile: profile, page: page, score: 7));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  }

  testWidgets('menu pages show English text', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.settings));
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('SOUND'), findsOneWidget);
    expect(find.text('VIBRATION'), findsOneWidget);
    await tester.pumpWidget(_menu(profile: profile));
    expect(find.text('BALL'), findsOneWidget);
    expect(find.text('CHALLENGES'), findsOneWidget);
    expect(find.text('BACKGROUND'), findsOneWidget);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.balls));
    expect(find.text('CLASSIC'), findsOneWidget);
    expect(find.text('SNAKESKIN'), findsOneWidget);
    await tester.pumpWidget(
      _menu(profile: profile, page: MenuPage.backgrounds),
    );
    expect(find.text('COMIC PAPER'), findsOneWidget);
    expect(find.text('NIGHT CITY'), findsOneWidget);
    expect(find.text('FROM GALLERY'), findsOneWidget);
    await tester.pumpWidget(
      _menu(profile: profile, page: MenuPage.pause, score: 27),
    );
    expect(find.text('SCORE 27'), findsOneWidget);
    expect(find.bySemanticsLabel('PAUSED'), findsOneWidget);
    expect(find.text('RESUME'), findsOneWidget);
  });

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
    expect(find.text('Your first record awaits'), findsOneWidget);
    await profile.recordScore(4);
    await profile.recordScore(15);
    await tester.pump();
    expect(find.text('Your first record awaits'), findsNothing);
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
    expect(find.text('COMPLETED!'), findsOneWidget);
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

  testWidgets('challenge cards and result use English text', (tester) async {
    final profile = PlayerProfile();
    addTearDown(profile.dispose);
    await tester.pumpWidget(_menu(profile: profile, page: MenuPage.challenges));
    for (final definition in nbaChallenges) {
      expect(find.text(definition.playerName.toUpperCase()), findsOneWidget);
      expect(find.text(definition.title.toUpperCase()), findsOneWidget);
      expect(find.text(definition.description), findsOneWidget);
    }
    expect(find.text('ACCEPT CHALLENGE'), findsNWidgets(6));
    await tester.pumpWidget(
      MaterialApp(
        home: ChallengeResultPanel(
          definition: nbaChallenges.first,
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
            failureReason: 'Time is up',
            score: 12,
            onRetry: () {},
            onHome: () {},
          ),
        ),
      ),
    );
    expect(find.text('Time is up'), findsOneWidget);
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
      {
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
