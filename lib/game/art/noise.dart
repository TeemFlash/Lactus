/// Deterministic noise in [0, 1) for decorations that must not flicker.
double hash01(int a, [int b = 0, int c = 0]) {
  var h = a * 374761393 + b * 668265263 + c * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFFFF) / 0x1000000;
}

/// Smooth value noise in [0, 1) on a grid of whole cells, wrapping every
/// [period] cells across so a texture made with it tiles side by side.
double smoothNoise(double x, double y, {required int period, int seed = 0}) {
  final x0 = x.floor();
  final y0 = y.floor();
  double at(int gx, int gy) => hash01(gx % period, gy, seed);
  final fx = x - x0;
  final fy = y - y0;
  final sx = fx * fx * (3 - 2 * fx);
  final sy = fy * fy * (3 - 2 * fy);
  final top = at(x0, y0) + (at(x0 + 1, y0) - at(x0, y0)) * sx;
  final bottom = at(x0, y0 + 1) + (at(x0 + 1, y0 + 1) - at(x0, y0 + 1)) * sx;
  return top + (bottom - top) * sy;
}
