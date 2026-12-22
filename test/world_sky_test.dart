import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/highland_art.dart';
import 'package:hoop_flick/game/art/ice_art.dart';
import 'package:hoop_flick/game/art/moon_art.dart';
import 'package:hoop_flick/game/art/noise.dart';
import 'package:hoop_flick/game/art/sky_pixels.dart';
import 'package:hoop_flick/game/art/stadium_art.dart';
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

  test('the sun lights the Moon from the side: lit walls, long shadows', () {
    final horizon = lunarHorizon(width: 270, height: 90, seed: 5);
    final painted = horizon.pixels.where((c) => c != 0).toList();
    final lit = painted
        .where((c) => c == lunarSurface[0] || c == lunarSurface[1])
        .length;
    final shadows = painted.where((c) => !lunarSurface.contains(c)).length;
    expect(lit, greaterThan(painted.length * 0.03));
    expect(shadows, greaterThan(painted.length * 0.02));
    // Every tone of the dust shows somewhere.
    for (final tone in lunarSurface) {
      expect(painted, contains(tone));
    }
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

  test(
    'a volcano stands over far peaks and lava runs down from its crater',
    () {
      var craterX = -1;
      var craterY = -1;
      final volcano = volcanoRange(
        width: 270,
        height: 144,
        seed: 17,
        crater: (x, y) {
          craterX = x;
          craterY = y;
        },
      );
      for (var x = 0; x < volcano.width; x++) {
        expect(
          volcano.at(x, volcano.height - 1),
          isNot(0),
          reason: 'column $x',
        );
      }
      // The crater is the top of the cone, with sky above it.
      expect(craterY, lessThan(volcano.height * 0.2));
      expect(volcano.at(craterX, craterY - 1), 0);
      for (var x = 0; x < volcano.width; x++) {
        if ((x - craterX).abs() < 20) continue;
        expect(volcano.at(x, craterY), 0, reason: 'nothing as high at $x');
      }
      // Glowing lava shows at the rim and well down the flanks.
      const glowing = {0xFFFFE27A, 0xFFFFA02E, 0xFFE0521C};
      var rim = 0;
      var flanks = 0;
      for (var y = 0; y < volcano.height; y++) {
        for (var x = 0; x < volcano.width; x++) {
          if (!glowing.contains(volcano.at(x, y))) continue;
          if (y <= craterY + 3) rim++;
          if (y > craterY + volcano.height * 0.4) flanks++;
        }
      }
      expect(rim, greaterThan(8));
      expect(flanks, greaterThan(20));
    },
  );

  test('ash clouds only darken the sky they hang in', () {
    const stops = [0xFF000010, 0xFF000020, 0xFF000030];
    final sky = bandedSky(120, 200, stops, seam: 12);
    final clear = List.of(sky.pixels);
    ashClouds(sky, count: 6, seed: 4, dark: 0xFF000001, lit: 0xFF000002);
    var changed = 0;
    for (var i = 0; i < sky.pixels.length; i++) {
      if (sky.pixels[i] == clear[i]) continue;
      changed++;
      expect(sky.pixels[i], anyOf(0xFF000001, 0xFF000002));
    }
    expect(changed, greaterThan(200));
    // The bottom of the sky stays clear above the volcano.
    for (var x = 0; x < sky.width; x++) {
      expect(sky.at(x, sky.height - 1), stops.last);
    }
  });

  test('smooth noise wraps across so a scrolling texture has no seam', () {
    for (var y = 0.0; y < 6; y += 0.37) {
      expect(
        smoothNoise(0, y, period: 9, seed: 3),
        smoothNoise(9, y, period: 9, seed: 3),
      );
      final value = smoothNoise(4.2, y, period: 9, seed: 3);
      expect(value, inInclusiveRange(0, 1));
    }
    // Neighbouring samples are close: it is smooth, not static.
    for (var x = 0.0; x < 9; x += 0.05) {
      final step =
          smoothNoise(x + 0.05, 1.3, period: 9) -
          smoothNoise(x, 1.3, period: 9);
      expect(step.abs(), lessThan(0.2));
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

  test('alpine peaks stand on the bottom edge and carry snow', () {
    const colors = AlpineColors(
      snow: 0xFF000001,
      snowShade: 0xFF000002,
      rock: 0xFF000003,
      rockShade: 0xFF000004,
      rockDark: 0xFF000005,
      haze: 0xFF000006,
    );
    final range = alpineRange(width: 160, height: 70, seed: 5, colors: colors);
    for (var x = 0; x < range.width; x++) {
      expect(range.at(x, range.height - 1) >>> 24, isNonZero, reason: '$x');
    }
    final top = [for (var x = 0; x < range.width; x++) range.at(x, 0)];
    expect(top.where((c) => c == 0).length, greaterThan(range.width ~/ 2));
    expect(range.pixels.where((c) => c == colors.snow).length, greaterThan(40));
  });

  test('alpine faces are lit and shaded, with snow streaks over rock', () {
    const colors = AlpineColors(
      snow: 0xFF000001,
      snowShade: 0xFF000002,
      rock: 0xFF000003,
      rockShade: 0xFF000004,
      rockDark: 0xFF000005,
      haze: 0xFF000006,
    );
    final range = alpineRange(
      width: 200,
      height: 90,
      seed: 23,
      colors: colors,
      haze: 0.1,
    );
    int count(int color) => range.pixels.where((c) => c == color).length;
    // Snow in the light and in the shade, and rock in every tone.
    expect(count(colors.snow), greaterThan(60));
    expect(count(colors.snowShade), greaterThan(60));
    expect(count(colors.rock), greaterThan(20));
    expect(count(colors.rockShade), greaterThan(20));
    expect(count(colors.rockDark), greaterThan(20));
  });

  test('the aurora is brightest over its hem and fades upwards', () {
    final curtain = auroraCurtain(columns: 32, rows: 40, seed: 5, glow: 4);
    double alpha(int y) {
      var sum = 0;
      for (var x = 0; x < curtain.width; x++) {
        sum += curtain.at(x, y) >>> 24;
      }
      return sum / curtain.width;
    }

    expect(alpha(38), greaterThan(alpha(20)));
    expect(alpha(20), greaterThan(alpha(3)));
    // The hem is bright all along; the glow under it is softer.
    expect(alpha(39), greaterThan(150));
    expect(alpha(42), lessThan(alpha(39)));
    expect(alpha(42), greaterThan(0));
    // Rays: strips of their own brightness.
    final strips = {
      for (var x = 0; x < curtain.width; x++) curtain.at(x, 30) >>> 24,
    };
    expect(strips.length, greaterThan(2));
  });

  test('Santa flies across the ice sky now and then, each way in turn', () {
    expect(IceSky.santaAt(0), isNull);
    final first = IceSky.santaAt(IceSky.santaEvery / 2)!;
    final second = IceSky.santaAt(IceSky.santaEvery * 1.5)!;
    expect(first.across, closeTo(0.5, 0.01));
    expect(first.right, isNot(second.right));
    final later = IceSky.santaAt(IceSky.santaEvery / 2 + 1)!;
    expect(later.across, greaterThan(first.across));
  });

  test('the flag on the Moon is sky blue with a gold sun', () {
    final flag = kazakhFlag();
    final colors = flag.pixels.toList();
    int count(bool Function(int r, int g, int b) test) => colors
        .where((c) => c >>> 24 != 0)
        .where((c) => test((c >> 16) & 255, (c >> 8) & 255, c & 255))
        .length;
    final blue = count((r, g, b) => b > 150 && g > 120 && r < 120);
    final gold = count((r, g, b) => r > 200 && g > 150 && b < 110);
    expect(blue, greaterThan(300));
    expect(gold, greaterThan(30));
  });

  test('the stadium stands rise from the pitch, with rings and a judge', () {
    final stands = stadiumStands(width: 270, height: 216, seed: 5);
    final image = stands.image;
    // The earth under the pitch fills the bottom; the sky shows over the
    // towers.
    for (var x = 0; x < image.width; x++) {
      expect(image.at(x, image.height - 1) >>> 24, isNonZero, reason: '$x');
    }
    final row = [for (var x = 0; x < image.width; x++) image.at(x, 0)];
    expect(row.where((c) => c == 0).length, greaterThan(image.width ~/ 2));
    // Six gold goal rings on poles, sand round their feet at both ends.
    expect(image.pixels.where((c) => c == 0xFFE8B84A).length, greaterThan(90));
    final low = image.height - 16;
    expect(image.at(2, low), 0xFFE8D29C, reason: 'sand on the left');
    expect(image.at(image.width - 3, low), 0xFFE8D29C, reason: 'and right');
    // Towers in the teams' chequered cloth.
    for (final team in stadiumTeams) {
      expect(
        image.pixels.where((c) => c == team.cloth).length,
        greaterThan(40),
        reason: team.cloth.toRadixString(16),
      );
    }
    // A flag on every tower, lanterns on the towers and by the gates, and
    // a crowd that can cheer.
    expect(stands.flags.length, greaterThanOrEqualTo(6));
    for (final (x, y, team) in stands.flags) {
      expect(image.contains(x, y), isTrue);
      expect(team, inInclusiveRange(0, stadiumTeams.length - 1));
    }
    expect(stands.lamps.length, greaterThanOrEqualTo(6));
    expect(stands.crowd.length, greaterThan(100));
    for (final (x, y, skin) in stands.crowd.take(20)) {
      expect(image.at(x + 1, y + 1), skin, reason: 'a face under the hair');
    }
    // The wizard stands on the deck of the judges' tower, above the seats.
    final (x, y) = stands.wizard;
    expect(image.at(x, y) >>> 24, isNonZero, reason: 'the deck');
    expect(y, lessThan(image.height * 0.6));
    expect(y - wizardSprite(0).height, greaterThan(0));
  });

  test('the wizard casts now and then, riders sweep across, fans cheer', () {
    const every = StadiumSky.castEvery;
    const time = StadiumSky.castTime;
    expect(StadiumSky.castAt(0), isNull);
    expect(StadiumSky.castAt(every - time / 2), closeTo(0.5, 0.01));
    expect(StadiumSky.castAt(every + 0.1), isNull);
    // He raises the wand to cast.
    expect(wandTip(1).$2, lessThan(wandTip(0).$2));
    final raised = wizardSprite(1);
    expect(raised.at(wandTip(1).$1, wandTip(1).$2) >>> 24, isNonZero);
    expect(raised.pixels, isNot(wizardSprite(0).pixels));
    // Riders cross each way in turn.
    expect(StadiumSky.ridersAt(0), isNull);
    final first = StadiumSky.ridersAt(StadiumSky.ridersEvery / 2)!;
    final second = StadiumSky.ridersAt(StadiumSky.ridersEvery * 1.5)!;
    expect(first.across, closeTo(0.5, 0.01));
    expect(first.right, isNot(second.right));
    // A wave runs along the stands, then the crowd sits a while.
    expect(StadiumSky.waveAt(StadiumSky.waveTime / 2), closeTo(0.5, 0.01));
    expect(StadiumSky.waveAt(StadiumSky.waveTime + 1), isNull);
    expect(StadiumSky.waveAt(StadiumSky.waveEvery + 0.1), isNotNull);
  });

  test('a rider wears a pointed hat and sits on a broom', () {
    final rider = broomRider(
      0,
      robe: 0xFF6A3EA8,
      hat: 0xFF4A2A86,
      scarf: 0xFFEA8030,
      hair: 0xFFE0903A,
    );
    // The crown of the hat is the top of the picture, the straw the back.
    final top = [
      for (var x = 0; x < rider.width; x++)
        if (rider.at(x, 0) != 0) x,
    ];
    expect(top, isNotEmpty);
    expect(rider.at(0, 13) >>> 24, isNonZero, reason: 'straw at the back');
    expect(rider.at(rider.width - 1, 13) >>> 24, isNonZero, reason: 'handle');
    expect(rider.pixels.where((c) => c == 0xFF4A2A86).length, greaterThan(8));
    expect(
      broomRider(1, robe: 1, hat: 2, scarf: 3, hair: 4).pixels,
      isNot(broomRider(0, robe: 1, hat: 2, scarf: 3, hair: 4).pixels),
      reason: 'the cape flutters',
    );
  });

  test('a summer cloud is white on top and blue-grey underneath', () {
    final cloud = cumulus(width: 90, height: 32, seed: 1);
    int count(int Function(int y) rows, int color) {
      var n = 0;
      for (var y = rows(0); y < rows(1); y++) {
        for (var x = 0; x < cloud.width; x++) {
          if (cloud.at(x, y) == color) n++;
        }
      }
      return n;
    }

    final half = cloud.height ~/ 2;
    final whiteTop = count((e) => e == 0 ? 0 : half, 0xFFFFFFFF);
    final whiteBottom = count((e) => e == 0 ? half : cloud.height, 0xFFFFFFFF);
    expect(whiteTop, greaterThan(whiteBottom));
    // The flat underside is the deepest shade, and the corners are sky.
    expect(cloud.at(cloud.width ~/ 2, cloud.height - 1), 0xFF90AADA);
    expect(cloud.at(0, 0), 0);
    expect(cloud.at(cloud.width - 1, 0), 0);
  });

  test('green mountains: bare rock on top, forest and haze at the foot', () {
    const colors = HighlandColors(
      grass: [0xFF9CCB64, 0xFF7CB454, 0xFF5E984A, 0xFF487E44],
      rock: [0xFFC8C8BE, 0xFFA2A6A2, 0xFF7E8686, 0xFF5E686C],
      forest: [0xFF4C8A48, 0xFF33683C, 0xFF224C30],
      haze: 0xFF8CBCD8,
    );
    final range = highlandRange(
      width: 200,
      height: 100,
      seed: 9,
      colors: colors,
      low: 0.5,
    );
    // Every column stands on the bottom edge, in the haze.
    for (var x = 0; x < range.width; x++) {
      expect(range.at(x, range.height - 1), colors.haze, reason: '$x');
    }
    int share(Iterable<int> tones, int from, int to) {
      var hits = 0;
      var all = 0;
      for (var y = from; y < to; y++) {
        for (var x = 0; x < range.width; x++) {
          final c = range.at(x, y);
          if (c == 0) continue;
          all++;
          if (tones.contains(c)) hits++;
        }
      }
      return all == 0 ? 0 : hits * 100 ~/ all;
    }

    // Rock on the summits, forest low down.
    expect(share(colors.rock, 0, 35), greaterThan(share(colors.rock, 55, 75)));
    expect(share(colors.forest, 55, 75), greaterThan(12));
    expect(share(colors.forest, 0, 25), lessThan(10));
  });

  test('a wood of round trees and pines stands on a meadow', () {
    final wood = woodland(width: 200, height: 60, seed: 4);
    for (var x = 0; x < wood.width; x++) {
      expect(wood.at(x, wood.height - 1) >>> 24, isNonZero, reason: '$x');
    }
    // Treetops break the skyline: some columns are sky high up, some not.
    final row = [for (var x = 0; x < wood.width; x++) wood.at(x, 30)];
    expect(row.where((c) => c == 0), isNotEmpty);
    expect(row.where((c) => c != 0), isNotEmpty);
    expect(
      wood.pixels.where((c) => c == 0xFF5A3A22),
      isNotEmpty,
      reason: 'a trunk',
    );
  });

  test('the citadel floats on a rock that narrows to a point', () {
    final citadel = floatingCitadel();
    final image = citadel.image;
    int widthAt(int y) =>
        [for (var x = 0; x < image.width; x++) image.at(x, y)]
            .where((c) => c != 0 && c != 0xFFFFFFFF && c != 0xFFCDE6FA)
            .length;
    // Wide at the grass, narrow below, open sky all round the bottom.
    expect(widthAt(56), greaterThan(widthAt(80) * 2));
    expect(image.at(2, image.height - 1), 0);
    expect(image.at(image.width - 3, image.height - 1), 0);
    // The waterfall pours over the lip and is lost in spray.
    final fall = citadel.fall;
    var water = 0;
    for (var y = fall.top; y < fall.bottom; y++) {
      if (image.at(fall.x, y) == 0xFFFFFFFF) water++;
    }
    expect(water, greaterThan((fall.bottom - fall.top) ~/ 2));
    // The copper dome of the observatory catches the light.
    expect(image.pixels.where((c) => c == 0xFF7ED6C0), isNotEmpty);
  });
}
