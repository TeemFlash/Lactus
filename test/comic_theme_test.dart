import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

void main() {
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
}
