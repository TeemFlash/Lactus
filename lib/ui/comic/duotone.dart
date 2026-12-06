import 'package:flutter/widgets.dart';

/// Duotone filter: luminance mapped from [dark] (shadows) to [light]
/// (highlights), with [contrast] around mid grey. Applied on the image paint,
/// so it costs no extra layer.
ColorFilter duotoneFilter(Color dark, Color light, {double contrast = 1}) {
  const lum = [0.2126, 0.7152, 0.0722];
  List<double> row(double d, double l) {
    final span = l - d;
    return [
      for (final w in lum) span * contrast * w,
      0,
      255 * (d + span * (0.5 - 0.5 * contrast)),
    ];
  }

  return ColorFilter.matrix([
    ...row(dark.r, light.r),
    ...row(dark.g, light.g),
    ...row(dark.b, light.b),
    0,
    0,
    0,
    1,
    0,
  ]);
}
