import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/ui/pixel_border.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a pixel frame cuts its corners in square steps', () {
    const rect = Rect.fromLTWH(0, 0, 100, 40);
    final path = PixelBorder.stepped(rect, 3, 2);
    // The very corners are cut away; the edges and the middle are in.
    for (final corner in [
      const Offset(0.5, 0.5),
      const Offset(99.5, 0.5),
      const Offset(0.5, 39.5),
      const Offset(99.5, 39.5),
    ]) {
      expect(path.contains(corner), isFalse, reason: '$corner');
    }
    expect(path.contains(const Offset(50, 20)), isTrue);
    expect(path.contains(const Offset(6.5, 0.5)), isTrue);
    expect(path.contains(const Offset(0.5, 6.5)), isTrue);
    // One step in, the first step is filled; the cut is square, not round.
    expect(path.contains(const Offset(3.5, 3.5)), isTrue);
    expect(path.contains(const Offset(2.5, 0.5)), isFalse);
  });

  test('a tiny frame keeps a shape', () {
    final path = PixelBorder.stepped(const Rect.fromLTWH(0, 0, 4, 4), 3, 3);
    expect(path.contains(const Offset(2, 2)), isTrue);
  });
}
