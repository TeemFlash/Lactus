import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;

/// The flags of the Wizard Stadium, drawn in code so that they flap; the
/// stadium itself is a picture (`stadium_picture.dart`). Pure Dart.

/// The teams' colours, cloth and stripe: violet and gold, rose and silver,
/// orange and chocolate, teal and sand.
const stadiumFlags = [
  (cloth: 0xFF7A3FB4, stripe: 0xFFF0C850),
  (cloth: 0xFFB04A86, stripe: 0xFFEEF0F4),
  (cloth: 0xFFE8702A, stripe: 0xFF5A3422),
  (cloth: 0xFF1F9A8A, stripe: 0xFFE6D8B6),
];

/// The flag on top of a tower, flapping in the wind from the left, with a
/// swallowtail at its free end: [frame] 0 to 2; [color] with a stripe of
/// [trim] along the middle.
PixelImage towerFlag(int frame, int color, int trim) {
  const w = 22;
  const h = 12;
  final image = PixelImage(w, h);
  final light = _mix(color, 0xFFFFFFFF, 0.32);
  final dark = _mix(color, 0xFF000000, 0.28);
  final edge = _mix(color, 0xFF000000, 0.55);
  for (var x = 0; x < w; x++) {
    final phase = x * 0.42 - frame * 2.1;
    final wave = (math.sin(phase) * (0.3 + x / w) * 1.8).round();
    final fold = math.cos(phase);
    // The swallowtail: a notch in the middle rows near the free end.
    final notch = x < w - 6 ? -1 : (x - (w - 6)) ~/ 2;
    for (var y = 0; y < 7; y++) {
      if (notch >= 0 && (y - 3).abs() <= notch) continue;
      var c = switch (y) {
        0 => light,
        6 => edge,
        3 => trim,
        _ => y > 3 ? dark : color,
      };
      if (x == w - 1 || (notch >= 0 && (y - 3).abs() == notch + 1)) {
        c = _mix(c, 0xFF000000, 0.3);
      }
      if (fold > 0.55) c = _mix(c, 0xFFFFFFFF, 0.12);
      if (fold < -0.55) c = _mix(c, 0xFF000000, 0.14);
      image.put(x, y + 2 + wave, c);
    }
  }
  return image;
}

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}
