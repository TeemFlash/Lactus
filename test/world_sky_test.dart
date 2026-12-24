import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart' show decodeImageFromList;
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/art/ice_art.dart';
import 'package:hoop_flick/game/art/island_pixels.dart' show PixelImage;
import 'package:hoop_flick/game/art/moon_art.dart';
import 'package:hoop_flick/game/art/noise.dart';
import 'package:hoop_flick/game/art/castaway.dart';
import 'package:hoop_flick/game/art/moon_ground.dart';
import 'package:hoop_flick/game/art/sky_pixels.dart';
import 'package:hoop_flick/game/art/star_data.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/game/art/world_skies.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
  });

  group('the stars over the Moon', () {
    double apart(
      (double, double, double, double) a,
      (double, double, double, double) b,
    ) => math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

    final sirius = moonStars.first;
    final rigel = moonStars.firstWhere((s) => (s.$3 - 0.18).abs() < 0.03);
    final betelgeuse = moonStars.firstWhere((s) => s.$4 > 1.4 && s.$3 < 0.7);
    final aldebaran = moonStars.firstWhere(
      (s) => s.$4 > 1.4 && s.$3 > 0.7 && s.$3 < 1,
    );

    test('stand as far apart as in the real sky', () {
      expect(sirius.$3, closeTo(-1.44, 0.05));
      // Degrees between them, measured on the real sky; the flat map
      // stretches them a little.
      expect(apart(rigel, betelgeuse), closeTo(18.6, 1));
      expect(apart(betelgeuse, aldebaran), closeTo(21.4, 1.2));
      expect(apart(sirius, betelgeuse), closeTo(27.1, 2.5));
    });

    test('are not mirrored, and have their own colours', () {
      // Orion upright: Betelgeuse is upper left of Rigel, Aldebaran is to
      // the upper right of Betelgeuse and Sirius below them.
      expect(betelgeuse.$1, lessThan(rigel.$1));
      expect(betelgeuse.$2, lessThan(rigel.$2));
      expect(aldebaran.$1, greaterThan(betelgeuse.$1));
      expect(aldebaran.$2, lessThan(betelgeuse.$2));
      expect(sirius.$2, greaterThan(rigel.$2));
      expect(starColor(betelgeuse.$4), isNot(starColor(rigel.$4)));
    });

    test('are painted where the map puts them', () {
      final map = StarMap(270, 585);
      final sky = PixelImage(270, 585);
      paintStars(sky, map);
      for (final star in [sirius, rigel, betelgeuse, aldebaran]) {
        final (x, y) = map.at(star.$1, star.$2);
        expect(sky.at(x, y) & 0xFF, greaterThan(0xE0));
      }
    });

    test('are joined by straight lines that stop short of them', () {
      final map = StarMap(270, 585);
      final lines = figureLines(map, 4);
      expect(lines.length % 4, 0);
      expect(lines.length ~/ 4, greaterThan(40));
      // Each line lies on the way between two stars of the figures.
      final ends = [
        for (final name in shownFigures)
          for (final (ax, ay, bx, by) in moonFigures[name]!)
            (map.at(ax, ay), map.at(bx, by)),
      ];
      for (var i = 0; i < lines.length; i += 4) {
        final x = lines[i] / 4 - 0.5;
        final y = lines[i + 1] / 4 - 0.5;
        expect(
          ends.any((e) {
            final dx = e.$2.$1 - e.$1.$1;
            final dy = e.$2.$2 - e.$1.$2;
            final length = math.sqrt(dx * dx + dy * dy);
            final along = math.sqrt(
              math.pow(x - e.$1.$1, 2) + math.pow(y - e.$1.$2, 2),
            );
            final off = (x - e.$1.$1) * dy - (y - e.$1.$2) * dx;
            return length > 0 &&
                (along - 4).abs() < 0.01 &&
                (off / length).abs() < 0.01;
          }),
          isTrue,
        );
      }
    });
  });

  test('the ground of the Moon is bare grey, pitted with craters', () {
    const room = 12;
    final tops = [for (var x = 0; x < 270; x++) room + x ~/ 20];
    final ground = moonGround(height: 280, tops: tops, seed: 3);
    var lit = 0;
    var dark = 0;
    for (var x = 0; x < tops.length; x++) {
      for (var y = tops[x]; y < 280; y++) {
        final c = ground.at(x, y);
        expect(c, isNot(0), reason: 'solid at $x, $y');
        final r = c >> 16 & 255;
        final b = c & 255;
        expect((r - b).abs(), lessThan(24), reason: 'grey at $x, $y');
        if (y > tops[x] + 90) continue;
        if (r > 200) lit++;
        if (r < 80) dark++;
      }
    }
    // Lit walls and shadows of craters, both plain to see.
    expect(lit, greaterThan(800));
    expect(dark, greaterThan(1500));
  });

  test('the castaway dances on the Moon', () {
    final frames = [for (var i = 0; i < castawayFrames; i++) castaway(i)];
    expect(frames[0].pixels, isNot(frames[1].pixels));
    for (final frame in frames) {
      expect(frame.width, castawayWidth * castawayScale);
      expect(frame.height, castawayHeight * castawayScale);
      expect(frame.pixels.where((c) => c != 0).length, greaterThan(700));
    }
    expect(MoonSky.castawayFrame(0), 0);
    expect(MoonSky.castawayFrame(1.5 / castawayRate), 1);
    expect(MoonSky.castawayFrame(castawayFrames / castawayRate), 0);
  });

  test('ground starts on its surface line with a lit rim', () {
    final tops = [for (var x = 0; x < 60; x++) 10 + x ~/ 6];
    for (final colors in [snowGround, fireGround]) {
      final ground = groundFill(
        height: 40,
        tops: tops,
        colors: colors,
        seed: 2,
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

  test('the Earths turn slowly and stop when they collide', () {
    const hit = MoonSky.approachTime;
    expect(MoonSky.earthFrame(0), 0);
    const step = MoonSky.earthTurn / MoonSky.earthFrames;
    expect(MoonSky.earthFrame(step * 1.5), 1);
    expect(MoonSky.earthFrame(hit / 2), isNot(MoonSky.earthFrame(hit)));
    for (final later in [0.1, 3.0, 60.0, 600.0]) {
      expect(MoonSky.earthFrame(hit + later), MoonSky.earthFrame(hit));
    }
  });

  test('the other Earth drifts in unhurriedly and stays where it sank in', () {
    const hit = MoonSky.approachTime;
    // It starts out of sight and comes nearer all the time, slowly.
    expect(MoonSky.apart(0), greaterThan(250));
    for (var t = 0.0; t < hit + 10; t += 0.1) {
      final step = MoonSky.apart(t) - MoonSky.apart(t + 0.1);
      expect(step, inInclusiveRange(-1e-9, 2.0), reason: 'at $t');
    }
    expect(MoonSky.collided(hit - 0.1), isFalse);
    expect(MoonSky.collided(hit), isTrue);
    expect(MoonSky.apart(hit - 0.01), closeTo(75, 0.1));
    expect(MoonSky.apart(hit + 5), closeTo(65.2, 0.1));
    expect(MoonSky.apart(hit + 500), MoonSky.apart(hit + 5));
    // The crash plays once; what is left goes round and round.
    expect(MoonSky.impactFrame(hit), 0);
    for (var t = hit; t < hit + 60; t += 0.13) {
      final frame = MoonSky.impactFrame(t);
      if (t < hit + MoonSky.crashTime) {
        expect(frame, lessThan(MoonSky.crashFrames));
      } else {
        expect(
          frame,
          inInclusiveRange(
            MoonSky.crashFrames,
            MoonSky.crashFrames + MoonSky.restFrames - 1,
          ),
        );
      }
    }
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

  test('the stadium picture has the proportions of the arena', () async {
    final image = await decodeImageFromList(
      File('assets/worlds/stadium.jpg').readAsBytesSync(),
    );
    expect((image.width, image.height), (1344, 756));
    expect(
      image.width / image.height,
      closeTo(GameConfig.arenaWidth / GameConfig.arenaHeight, 1e-6),
    );
  });

  /// Checks a sheet of [columns] by [rows] cells of [width] by [height]
  /// pixels: each holds a figure of [solid] opaque pixels, clear of its
  /// corners.
  Future<void> expectSheet(
    String name, {
    required int columns,
    required int rows,
    required int width,
    required int height,
    required (int, int) solid,
  }) async {
    final sheet = await decodeImageFromList(
      File('assets/images/$name').readAsBytesSync(),
    );
    expect((sheet.width, sheet.height), (width * columns, height * rows));
    final data = (await sheet.toByteData())!;
    int alpha(int x, int y) => data.getUint8((y * sheet.width + x) * 4 + 3);
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final left = column * width;
        final top = row * height;
        var opaque = 0;
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            if (alpha(left + x, top + y) > 200) opaque++;
          }
        }
        final where = '$name $column, $row';
        expect(alpha(left + width - 1, top), 0, reason: where);
        expect(alpha(left, top + height - 1), 0, reason: where);
        expect(opaque, inInclusiveRange(solid.$1, solid.$2), reason: where);
      }
    }
  }

  test('five wizards of four frames each, cut clean out of the sky', () {
    return expectSheet(
      'wizards.png',
      columns: 4,
      rows: 5,
      width: 85,
      height: 69,
      solid: (900, 85 * 69 ~/ 2),
    );
  });

  test('the ball of the arena turns and squashes like the others', () {
    return expectSheet(
      'pixel_balls/arena.png',
      columns: 16,
      rows: 3,
      width: 34,
      height: 28,
      solid: (480, 680),
    );
  });

  test(
    'the gaps cover the painted wizards and balls and nothing else',
    () async {
      final gaps = await decodeImageFromList(
        File('assets/images/stadium_gaps.png').readAsBytesSync(),
      );
      final data = (await gaps.toByteData())!;
      bool covers(Vec2 at) {
        final x = (at.x * arenaPixels).round() - 424;
        final y = ((GameConfig.arenaHeight - at.y) * arenaPixels).round() - 208;
        if (x < 0 || y < 0 || x >= gaps.width || y >= gaps.height) return false;
        return data.getUint8((y * gaps.width + x) * 4 + 3) > 0;
      }

      // Five players and three balls of the match start where they are
      // painted.
      final match = SkyMatch(seed: 1);
      expect(match.flyers.where((f) => covers(f.position)), hasLength(5));
      expect(covers(match.winged), isTrue);
      expect(covers(match.spikedBalls.first.position), isTrue);
      expect(covers(arenaPoint(600, 450)), isFalse);
    },
  );
}
