import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/sky_pixels.dart';
import 'package:hoop_flick/game/art/world_skies.dart';

void main() {
  test('a banded sky runs from the first stop to the last', () {
    const stops = [0xFF000010, 0xFF000020, 0xFF000030, 0xFF000040];
    final sky = bandedSky(40, 120, stops, seam: 12);
    for (var x = 0; x < sky.width; x++) {
      expect(sky.at(x, 0), stops.first);
      expect(sky.at(x, sky.height - 1), stops.last);
    }
    final used = sky.pixels.toSet();
    expect(used, stops.toSet(), reason: 'every band shows, nothing else');
    // Rows only ever get lighter going down: a band never comes back.
    var last = 0;
    for (var y = 0; y < sky.height; y++) {
      final row = [
        for (var x = 0; x < sky.width; x++) stops.indexOf(sky.at(x, y)),
      ];
      final low = row.reduce((a, b) => a < b ? a : b);
      expect(low, greaterThanOrEqualTo(last - 1), reason: 'row $y');
      last = low;
    }
  });

  test(
    'a mountain range stands on the bottom edge with lit and shaded faces',
    () {
      const colors = RangeColors(
        rockLit: 0xFF000001,
        rockShade: 0xFF000002,
        snowLit: 0xFF000003,
        snowShade: 0xFF000004,
      );
      final range = mountainRange(
        width: 200,
        height: 60,
        seed: 3,
        colors: colors,
        low: 30,
        high: 58,
      );
      for (var x = 0; x < range.width; x++) {
        expect(range.at(x, range.height - 1), isNot(0), reason: 'column $x');
      }
      final used = range.pixels.toSet()..remove(0);
      expect(used, {
        colors.rockLit,
        colors.rockShade,
        colors.snowLit,
        colors.snowShade,
      });
      // Sky shows above the peaks.
      expect(
        [for (var x = 0; x < range.width; x++) range.at(x, 0)]
            .where((c) => c == 0),
        isNotEmpty,
      );
    },
  );

  test('the Moon curves away towards both edges', () {
    final horizon = lunarHorizon(width: 270, height: 90, seed: 5);
    int top(int x) {
      for (var y = 0; y < horizon.height; y++) {
        if (horizon.at(x, y) != 0) return y;
      }
      return horizon.height;
    }

    expect(top(135), lessThan(top(2)));
    expect(top(135), lessThan(top(267)));
    expect(horizon.at(135, top(135)), lunarSurface.first, reason: 'lit rim');
  });

  test('ground starts on its surface line with a lit rim', () {
    final tops = [for (var x = 0; x < 60; x++) 10 + x ~/ 6];
    for (final craters in [false, true]) {
      final ground = groundFill(
        height: 40,
        tops: tops,
        colors: craters ? lunarSurface : snowGround,
        seed: 2,
        craters: craters,
      );
      for (var x = 0; x < tops.length; x++) {
        expect(ground.at(x, tops[x] - 1), 0, reason: 'air above column $x');
        expect(ground.at(x, tops[x]), isNot(0), reason: 'surface at $x');
        expect(ground.at(x, ground.height - 1), isNot(0), reason: 'solid');
      }
    }
  });

  test('the Earth turns once in a while and keeps turning', () {
    expect(MoonSky.earthFrame(0), 0);
    final step = MoonSky.earthTurn / MoonSky.earthFrames;
    expect(MoonSky.earthFrame(step * 1.5), 1);
    expect(
      MoonSky.earthFrame(MoonSky.earthTurn - step / 2),
      MoonSky.earthFrames - 1,
    );
    expect(MoonSky.earthFrame(MoonSky.earthTurn + step / 2), 0);
    // Slowly: one full turn takes well over half a minute.
    expect(MoonSky.earthTurn, greaterThan(30));
  });
}
