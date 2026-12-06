import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/background_photo.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/ui/comic/halftone.dart';
import 'package:hoop_flick/ui/game_background.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('hoopflick-photo-test-');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'getApplicationDocumentsDirectory');
      return directory.path;
    });
  });

  tearDown(() async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    await directory.delete(recursive: true);
  });

  test('oversized photo is rejected before reading its contents', () async {
    final file = File('${directory.path}/oversized');
    final handle = await file.open(mode: FileMode.write);
    await handle.truncate(25 * 1024 * 1024 + 1);
    await handle.close();
    await expectLater(
      persistBackgroundPhoto(XFile(file.path)),
      throwsFormatException,
    );
    expect(Directory('${directory.path}/backgrounds').existsSync(), isFalse);
  });

  test('invalid photo does not remove the previous saved background', () async {
    final previous = File('${directory.path}/previous.png');
    await previous.writeAsString('previous photo');
    final invalid = File('${directory.path}/invalid');
    await invalid.writeAsString('This is not an image');
    await expectLater(
      persistBackgroundPhoto(XFile(invalid.path)),
      throwsA(isA<Exception>()),
    );
    expect(await previous.readAsString(), 'previous photo');
    expect(Directory('${directory.path}/backgrounds').existsSync(), isFalse);
  });

  test(
    'saved copies keep aspect ratio, cap longest side and never upscale',
    () async {
      for (final size in [(3840, 960), (960, 3840), (64, 128)]) {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder)
            .drawColor(const ui.Color(0xFFFF9900), ui.BlendMode.src);
        final picture = recorder.endRecording();
        final original = await picture.toImage(size.$1, size.$2);
        picture.dispose();
        final encoded = await original.toByteData(
          format: ui.ImageByteFormat.png,
        );
        original.dispose();
        final source = File('${directory.path}/source.png');
        await source.writeAsBytes(encoded!.buffer.asUint8List());
        final savedPath = await persistBackgroundPhoto(XFile(source.path));
        await source.delete();
        expect(savedPath, startsWith('${directory.path}/backgrounds/'));
        final saved = File(savedPath);
        expect(saved.existsSync(), isTrue);
        final codec = await ui.instantiateImageCodec(await saved.readAsBytes());
        final image = (await codec.getNextFrame()).image;
        expect(image.width, lessThanOrEqualTo(1920));
        expect(image.height, lessThanOrEqualTo(1920));
        expect(image.width / image.height, closeTo(size.$1 / size.$2, 0.001));
        if (size.$1 == 64) {
          expect(image.width, 64);
          expect(image.height, 128);
        }
        image.dispose();
        codec.dispose();
      }
    },
  );

  group('GameBackground', () {
    Future<PlayerProfile> pumpBackground(
      WidgetTester tester,
      String id, {
      String? photo,
    }) async {
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      if (photo != null) await profile.setPhoto(photo);
      await profile.selectBackground(id);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: GameBackground(profile: profile),
        ),
      );
      await tester.pump();
      return profile;
    }

    bool hasColor(WidgetTester tester, Color color) => tester
        .widgetList<ColoredBox>(find.byType(ColoredBox))
        .any((box) => box.color == color);

    testWidgets('comic paper is paper and halftone dots, no photo', (
      tester,
    ) async {
      await pumpBackground(tester, 'plain');
      expect(hasColor(tester, ComicColors.paper), isTrue);
      expect(find.byType(HalftoneBox), findsWidgets);
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const Key('custom-photo-background')), findsNothing);
      expect(find.byType(RepaintBoundary), findsWidgets);
    });

    testWidgets('night city is night ink with a magenta halftone skyline', (
      tester,
    ) async {
      await pumpBackground(tester, 'night');
      expect(hasColor(tester, ComicColors.night), isTrue);
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const Key('night-skyline')), findsOneWidget);
      final dots = tester.widgetList<HalftoneBox>(
        find.descendant(
          of: find.byKey(const Key('night-skyline')),
          matching: find.byType(HalftoneBox),
        ),
      );
      expect(
        dots.any(
          (box) =>
              box.color.withValues(alpha: 1) ==
              ComicColors.magenta.withValues(alpha: 1),
        ),
        isTrue,
      );
    });

    testWidgets('court keeps its photo under a paper halftone wash', (
      tester,
    ) async {
      await pumpBackground(tester, 'court');
      expect(find.byKey(const Key('court-background')), findsOneWidget);
      expect(find.byType(HalftoneBox), findsWidgets);
      expect(
        tester
            .widgetList<ColoredBox>(find.byType(ColoredBox))
            .any(
              (box) =>
                  box.color.withValues(alpha: 1) == ComicColors.paper &&
                  box.color.a < 1,
            ),
        isTrue,
      );
    });

    testWidgets('your photo gets an ink tint and halftone dots', (
      tester,
    ) async {
      await pumpBackground(tester, 'photo', photo: '/tmp/absent-bg-photo.jpg');
      expect(find.byKey(const Key('custom-photo-background')), findsOneWidget);
      expect(find.byType(HalftoneBox), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
