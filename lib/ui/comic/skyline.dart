import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// City silhouette drawn on a 390×230 board, stretched to [size].
Path skylinePath(Size size) {
  final path = Path()
    ..moveTo(0, 230)
    ..lineTo(0, 140)
    ..lineTo(34, 140)
    ..lineTo(34, 96)
    ..lineTo(64, 96)
    ..lineTo(64, 166)
    ..lineTo(98, 166)
    ..lineTo(98, 60)
    ..lineTo(142, 60)
    ..lineTo(142, 160)
    ..lineTo(168, 160)
    ..lineTo(168, 104)
    ..lineTo(208, 104)
    ..lineTo(208, 230)
    ..lineTo(236, 230)
    ..lineTo(236, 80)
    ..lineTo(288, 80)
    ..lineTo(288, 150)
    ..lineTo(322, 150)
    ..lineTo(322, 106)
    ..lineTo(370, 106)
    ..lineTo(370, 230)
    ..close();
  final sx = size.width / 390;
  final sy = size.height / 230;
  return path.transform(
    Float64List.fromList([sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
  );
}

/// Window spots on the same 390×230 board.
const skylineWindows = [
  (44.0, 120.0),
  (112.0, 88.0),
  (112.0, 108.0),
  (258.0, 104.0),
  (290.0, 130.0),
  (338.0, 150.0),
];

/// Clips its child to the city silhouette.
class SkylineClipper extends CustomClipper<Path> {
  const SkylineClipper();

  @override
  Path getClip(Size size) => skylinePath(size);

  @override
  bool shouldReclip(SkylineClipper oldClipper) => false;
}
