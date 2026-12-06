import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/ui/comic/burst.dart';
import 'package:hoop_flick/ui/comic/comic_panel.dart';
import 'package:hoop_flick/ui/comic/halftone.dart';
import 'package:hoop_flick/ui/comic/misprint_text.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(),
    child: Center(child: child),
  ),
);

void main() {
  testWidgets('ComicPanel with onTap is a semantic button and calls onTap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        ComicPanel(
          semanticLabel: 'PLAY',
          onTap: () => taps++,
          child: const SizedBox(width: 100, height: 60),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('PLAY')),
      matchesSemantics(label: 'PLAY', isButton: true, hasTapAction: true),
    );
    await tester.tap(find.byType(ComicPanel));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('ComicPanel hit area is at least 48x48', (tester) async {
    await tester.pumpWidget(
      _host(
        ComicPanel(onTap: () {}, child: const SizedBox(width: 10, height: 10)),
      ),
    );
    final size = tester.getSize(find.byType(ComicPanel));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('StarBurst centers its child', (tester) async {
    const key = Key('child');
    await tester.pumpWidget(
      _host(
        const StarBurst(
          width: 120,
          height: 80,
          child: SizedBox(key: key, width: 30, height: 20),
        ),
      ),
    );
    final burst = tester.getCenter(find.byType(StarBurst));
    final child = tester.getCenter(find.byKey(key));
    expect((burst - child).distance, lessThan(0.5));
  });

  testWidgets('MisprintText renders text once for semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        MisprintText('LACTUS', style: ComicText.display(40), glitchSlices: 2),
      ),
    );
    expect(find.bySemanticsLabel('LACTUS'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('HalftoneBox paints without error at 0 size', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 0,
          height: 0,
          child: HalftoneBox(color: ComicColors.red),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 50,
          height: 50,
          child: HalftoneBox(color: ComicColors.red, shape: BoxShape.circle),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('HalftoneBox caches one picture across opacities', (
    tester,
  ) async {
    final before = halftoneCacheSize;
    for (final o in [0.2, 0.5, 0.9]) {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 40,
            height: 40,
            child: HalftoneBox(color: ComicColors.cyan, spacing: 7, opacity: o),
          ),
        ),
      );
    }
    expect(halftoneCacheSize - before, 1);
  });
}
