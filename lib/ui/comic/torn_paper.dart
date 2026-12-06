import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Clips to a rectangle with jagged top and bottom edges. Seeded, so the
/// shape is identical on every run.
class TornPaperClipper extends CustomClipper<Path> {
  const TornPaperClipper({this.seed = 7, this.amplitude = 6, this.step = 14});

  final int seed;
  final double amplitude;
  final double step;

  @override
  Path getClip(Size size) {
    final rnd = math.Random(seed);
    final n = math.max(1, (size.width / step).floor());
    final dx = size.width / n;
    double jag() => rnd.nextDouble() * amplitude;
    final path = Path()..moveTo(0, jag());
    for (var i = 1; i <= n; i++) {
      path.lineTo(i * dx, jag());
    }
    path.lineTo(size.width, size.height - jag());
    for (var i = n - 1; i >= 0; i--) {
      path.lineTo(i * dx, size.height - jag());
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(TornPaperClipper old) =>
      old.seed != seed || old.amplitude != amplitude || old.step != step;
}
