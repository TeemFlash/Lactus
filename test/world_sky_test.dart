import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/highland_art.dart';
import 'package:hoop_flick/game/art/ice_art.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game/art/moon_art.dart';
import 'package:hoop_flick/game/art/noise.dart';
import 'package:hoop_flick/game/art/sky_pixels.dart';
import 'package:hoop_flick/game/art/stadium_art.dart';
import 'package:hoop_flick/game/art/stadium_scene.dart';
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

  test(
    'the stadium: eight towers round a striped pitch, rings at both ends',
    () {
      const width = 540;
      final scene = stadiumScene(width: width);
      final image = scene.image;
      expect(image.width, width);
      expect(image.height, stadiumSceneHeight(width));
      // The earth fills the bottom, sinking into the dark; the sky shows
      // between the towers at the top.
      for (var x = 0; x < width; x++) {
        final c = image.at(x, image.height - 1);
        expect(c >>> 24, isNonZero, reason: '$x');
        expect((c >> 16 & 255) + (c >> 8 & 255) + (c & 255), lessThan(120));
      }
      final row = [for (var x = 0; x < width; x++) image.at(x, 30)];
      expect(row.where((c) => c == 0).length, greaterThan(width ~/ 2));
      // A flag on every tower, in the colours of its team.
      expect(scene.flags.length, 8);
      for (final (x, y, team) in scene.flags) {
        expect(image.contains(x, y), isTrue);
        expect(team, inInclusiveRange(0, 3));
      }
      // The towers' chequered cloth, the emblems sewn on it.
      for (final team in stadiumTeams.take(4)) {
        expect(
          image.pixels.where((c) => c == team.cloth).length,
          greaterThan(40),
          reason: team.cloth.toRadixString(16),
        );
      }
      int count(bool Function(int c) test, int from, int to) {
        var n = 0;
        for (var y = 0; y < image.height; y++) {
          for (var x = from; x < to; x++) {
            if (test(image.at(x, y))) n++;
          }
        }
        return n;
      }

      // Three gold rings on poles at each end, and sand round their feet.
      bool gold(int c) => c == 0xFFE8BE48 || c == 0xFFF8D870;
      bool sand(int c) => c == 0xFFE8D29A || c == 0xFFD8BE84;
      expect(count(gold, 0, width ~/ 3), greaterThan(60));
      expect(count(gold, width * 2 ~/ 3, width), greaterThan(60));
      expect(
        count(gold, width ~/ 3, width * 2 ~/ 3),
        lessThan(8),
        reason: 'only the knobs on the flag poles',
      );
      expect(count(sand, 0, width ~/ 3), greaterThan(400));
      expect(count(sand, width * 2 ~/ 3, width), greaterThan(400));
      // A chalk line down the middle of the pitch.
      expect(
        count((c) => c == 0xFFF2F6EA, width ~/ 2 - 2, width ~/ 2 + 2),
        greaterThan(30),
      );
      // Spectators who can cheer, with faces; lanterns, four torches by the
      // two gates, and the scoreboard's display.
      expect(scene.crowd.length, greaterThan(40));
      for (final fan in scene.crowd) {
        expect(image.at(fan.x + 2, fan.y + 2), fan.skin, reason: 'a face');
      }
      expect(scene.lamps.length, greaterThanOrEqualTo(10));
      expect(scene.torches.length, 4);
      final (bx, by) = scene.board;
      expect(image.at(bx + 3, by + 2), 0xFF1E262E);
      expect(
        image.at(bx + stadiumBoardWidth - 1, by + stadiumBoardHeight - 1),
        0xFF1E262E,
      );
    },
  );

  test('riders sweep across, fans cheer, the scoreboard counts down', () {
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
    // The time left in the chase, rounded up; the match clock without one.
    expect(StadiumSky.clockText(30, 0), '0:30');
    expect(StadiumSky.clockText(9.2, 0), '0:10');
    expect(StadiumSky.clockText(0, 0), '0:00');
    expect(StadiumSky.clockText(null, 3), '1:33');
  });

  test('each team has an emblem of its own', () {
    bool covers(StadiumEmblem e, double u, double v) => emblemCovers(e, u, v);
    for (final e in StadiumEmblem.values) {
      expect(covers(e, 0.99, 0.99), isFalse, reason: '$e leaves the corner');
    }
    expect(covers(StadiumEmblem.star, 0, 0), isTrue);
    expect(covers(StadiumEmblem.star, 0, -0.9), isTrue, reason: 'a point');
    expect(covers(StadiumEmblem.star, 0, 0.9), isFalse, reason: 'between');
    expect(covers(StadiumEmblem.ring, 0, 0), isFalse);
    expect(covers(StadiumEmblem.ring, 0.75, 0), isTrue);
    expect(covers(StadiumEmblem.crescent, -0.7, 0), isTrue);
    expect(covers(StadiumEmblem.crescent, 0.5, 0), isFalse);
    expect(covers(StadiumEmblem.diamond, 0, 0.9), isTrue);
    expect(covers(StadiumEmblem.diamond, 0.85, 0), isFalse);
    expect(covers(StadiumEmblem.sun, 0, 0), isTrue);
    // Every team flies its own emblem.
    expect(stadiumTeams.map((t) => t.emblem).toSet().length, 5);
  });

  test('a tower flag flaps, forked at its free end', () {
    final frames = [for (var f = 0; f < 3; f++) towerFlag(f, 0xFF6E48BE, 1)];
    expect(frames[0].pixels, isNot(frames[1].pixels));
    for (final flag in frames) {
      final column = [
        for (var y = 0; y < flag.height; y++) flag.at(flag.width - 1, y),
      ];
      // The swallowtail: two tips with a gap between them.
      final solid = column.where((c) => c != 0).length;
      expect(solid, inInclusiveRange(1, 4));
      expect(flag.at(0, 2) >>> 24, isNonZero, reason: 'tied to the pole');
    }
  });

  test('a chasing wizard: pointed hat, face, broom; it aims a wand', () {
    final r = chaserRobes[0];
    PixelImage frame(int f) =>
        chaserSprite(f, robe: r.robe, hat: r.hat, scarf: r.scarf, hair: r.hair);
    final flying = frame(0);
    expect(flying.width, 56);
    expect(flying.height, 36);
    expect(
      [for (var x = 0; x < 56; x++) flying.at(x, 0)].where((c) => c != 0),
      isNotEmpty,
      reason: 'the tip of the hat at the top',
    );
    expect(flying.pixels.where((c) => c == 0xFFF2C8A0).length, greaterThan(20));
    expect(flying.at(4, 27) >>> 24, isNonZero, reason: 'straw at the back');
    expect(flying.at(55, 26) >>> 24, isNonZero, reason: 'the handle');
    expect(frame(1).pixels, isNot(flying.pixels), reason: 'the cape flutters');
    // Aiming, the wand points ahead with a light at its tip.
    expect(flying.at(53, 8), 0);
    expect(frame(2).at(53, 8), 0xFFFFF4C0);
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

  test('the castle stands on a grey cliff, a waterfall down its side', () {
    final castle = cliffCastle();
    final image = castle.image;
    // Slate roofs at the top, grey rock down to the bottom.
    expect(
      [
        for (var y = 0; y < 30; y++)
          for (var x = 0; x < 112; x++) image.at(x, y),
      ].where((c) => c == 0xFF6078AA || c == 0xFF4A6090),
      isNotEmpty,
    );
    int rockIn(int y) =>
        [for (var x = 0; x < image.width; x++) image.at(x, y)]
            .where((c) => c != 0)
            .length;
    expect(rockIn(image.height - 1), greaterThan(rockIn(70)));
    expect(image.at(0, 0), 0, reason: 'sky round the towers');
    // The waterfall runs down the cliff and is lost in spray.
    final fall = castle.fall;
    var water = 0;
    for (var y = fall.top; y < fall.bottom; y++) {
      if (image.at(fall.x, y) == 0xFFFFFFFF) water++;
    }
    expect(water, greaterThan((fall.bottom - fall.top) ~/ 2));
    expect(fall.x + fall.width, lessThanOrEqualTo(image.width));
  });

  test('mountains rise where their summits are put', () {
    const colors = HighlandColors(
      grass: [0xFF9CCB64, 0xFF7CB454, 0xFF5E984A, 0xFF487E44],
      rock: [0xFFC8C8BE, 0xFFA2A6A2, 0xFF7E8686, 0xFF5E686C],
      forest: [0xFF4C8A48, 0xFF33683C, 0xFF224C30],
      haze: 0xFF8CBCD8,
    );
    final range = highlandRange(
      width: 200,
      height: 100,
      seed: 1,
      colors: colors,
      peaks: [(x: 50, top: 95, left: 0.8, right: 0.8)],
    );
    int skyline(int x) {
      for (var y = 0; y < range.height; y++) {
        if (range.at(x, y) != 0) return y;
      }
      return range.height;
    }

    expect(skyline(50), lessThan(10));
    expect(skyline(150), greaterThan(skyline(50) + 40));
  });
}
