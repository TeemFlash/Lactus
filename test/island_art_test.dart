import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';

void main() {
  bool same(PixelImage a, PixelImage b) {
    if (a.width != b.width || a.height != b.height) return false;
    for (var i = 0; i < a.pixels.length; i++) {
      if (a.pixels[i] != b.pixels[i]) return false;
    }
    return true;
  }

  test('a seed always draws the same island', () {
    for (var seed = 0; seed < 20; seed++) {
      final a = generateIsland(seed: seed, width: 60);
      final b = generateIsland(seed: seed, width: 60);
      expect(same(a.image, b.image), isTrue, reason: 'seed $seed');
      expect(a.originX, b.originX);
      expect(a.surfaceY, b.surfaceY);
    }
  });

  test('different seeds draw different islands', () {
    final islands = [
      for (var seed = 0; seed < 12; seed++)
        generateIsland(seed: seed * 7919 + 3, width: 60).image,
    ];
    for (var i = 0; i < islands.length; i++) {
      for (var j = i + 1; j < islands.length; j++) {
        expect(same(islands[i], islands[j]), isFalse, reason: '$i $j');
      }
    }
  });

  test('the walkable top spans the island at its surface row', () {
    for (var width = 16; width <= 90; width += 7) {
      for (var seed = 0; seed < 8; seed++) {
        final island = generateIsland(seed: seed, width: width);
        final image = island.image;
        final where = 'width $width seed $seed';
        final left = island.originX - width ~/ 2;
        // The image is the island plus room for overhangs and props.
        expect(image.width, greaterThanOrEqualTo(width), reason: where);
        expect(left, greaterThanOrEqualTo(0), reason: where);
        expect(left + width, lessThanOrEqualTo(image.width), reason: where);
        // Solid along the top, apart from a few rounded corner pixels.
        var solid = 0;
        for (var x = left; x < left + width; x++) {
          if (image.at(x, island.surfaceY + 1) != 0) solid++;
        }
        expect(solid, greaterThanOrEqualTo(width - 6), reason: where);
        // A real body under the middle, not just a thin plank.
        for (var y = island.surfaceY + 1; y < island.surfaceY + 6; y++) {
          expect(image.at(island.originX, y), isNot(0), reason: '$where y$y');
        }
      }
    }
  });

  test('grass islands are painted with the Pixel Lands colours', () {
    const p = pixelLandsIslands;
    final palette = {
      p.grassOutline,
      ...p.grass,
      ...p.soil,
      p.soilOutline,
      ...p.rock,
      p.rockOutline,
      ...p.root,
      for (final (petal, middle) in p.flowers) ...[petal, middle],
      ...p.mushroom,
    };
    var painted = 0;
    var matching = 0;
    var grass = 0;
    var soil = 0;
    for (var seed = 0; seed < 30; seed++) {
      final image = generateIsland(seed: seed, width: 30 + seed * 2).image;
      for (final pixel in image.pixels) {
        if (pixel == 0) continue;
        painted++;
        if (palette.contains(pixel)) matching++;
        if (p.grass.contains(pixel)) grass++;
        if (p.soil.contains(pixel)) soil++;
      }
    }
    expect(matching / painted, greaterThanOrEqualTo(0.95));
    // Mostly earth under a green cap, like the reference islands.
    expect(soil / painted, greaterThan(0.35));
    expect(grass / painted, greaterThan(0.12));
  });

  test('every world keeps the shape of a seed and changes its look', () {
    for (var seed = 0; seed < 20; seed++) {
      final home = generateIsland(seed: seed, width: 50);
      for (final style in [
        IslandStyle.ice,
        IslandStyle.moon,
        IslandStyle.fire,
      ]) {
        final island = generateIsland(seed: seed, width: 50, style: style);
        final where = '${style.name} seed $seed';
        expect(island.surfaceY, home.surfaceY, reason: where);
        // A meteorite bulges out beside its top, so it has more room.
        if (style != IslandStyle.moon) {
          expect(island.originX, home.originX, reason: where);
          expect(island.image.width, home.image.width, reason: where);
        }
        // The body under the middle is solid in every style.
        final top = island.surfaceY + island.solidTop[island.originX];
        for (var y = top + 1; y < top + 6; y++) {
          expect(island.image.at(island.originX, y), isNot(0), reason: where);
        }
      }
    }
  });

  test('the solid outline follows the rock, not what hangs below it', () {
    for (final style in IslandStyle.values) {
      for (var seed = 0; seed < 10; seed++) {
        final island = generateIsland(seed: seed, width: 50, style: style);
        final where = '${style.name} seed $seed';
        // The walkable top is solid from its first row, across its width.
        final flat = style != IslandStyle.moon;
        expect(island.crest == null, flat, reason: where);
        expect(
          island.solidTop[island.originX],
          flat ? 0 : inInclusiveRange(0, 9),
          reason: where,
        );
        expect(island.solidBottom[island.originX], greaterThan(4));
        for (var x = 0; x < island.image.width; x++) {
          final top = island.solidTop[x];
          if (top < 0) continue;
          expect(island.solidBottom[x], greaterThanOrEqualTo(top));
          // The outline is painted where it starts.
          expect(island.image.at(x, island.surfaceY + top), isNot(0));
        }
      }
    }
  });

  test('a cracked island keeps its shape and shows cracks', () {
    for (var seed = 0; seed < 10; seed++) {
      final whole = generateIsland(seed: seed, width: 50);
      final cracked = generateIsland(seed: seed, width: 50, cracked: true);
      expect(cracked.solidTop, whole.solidTop);
      expect(cracked.solidBottom, whole.solidBottom);
      var changed = 0;
      for (var i = 0; i < whole.image.pixels.length; i++) {
        if (whole.image.pixels[i] != cracked.image.pixels[i]) changed++;
      }
      expect(changed, greaterThan(20), reason: 'seed $seed');
    }
  });

  test('the top of a meteorite is uneven, but the ball can lie on it', () {
    for (var seed = 0; seed < 60; seed++) {
      final width = 24 + seed;
      final rock = generateIsland(
        seed: seed,
        width: width,
        style: IslandStyle.moon,
      );
      final crest = rock.crest!;
      expect(crest.first.$1, -(width ~/ 2));
      expect(crest.last.$1 - crest.first.$1, closeTo(width, 1e-9));
      final downs = [for (final (_, down) in crest) down];
      expect(downs.reduce(math.min), closeTo(0, 1e-9), reason: 'seed $seed');
      expect(downs.reduce(math.max), greaterThan(1.3), reason: 'seed $seed');
      for (var i = 1; i < crest.length; i++) {
        final run = crest[i].$1 - crest[i - 1].$1;
        final slope = (crest[i].$2 - crest[i - 1].$2) / run;
        expect(run, greaterThan(0));
        // Friction holds it: rollFriction / (gravity * rollInertia).
        expect(slope.abs(), lessThan(0.29), reason: 'seed $seed');
        // The rock is painted right under the line the ball rests on.
        final x = (crest[i - 1].$1 + run / 2).floor();
        final down = crest[i - 1].$2 + slope * (x + 0.5 - crest[i - 1].$1);
        final top = rock.solidTop[rock.originX + x];
        expect(top, inInclusiveRange(down - 0.3, down + 1.5));
      }
    }
  });

  test('on the Moon the islands are broken, lit meteorites', () {
    for (var seed = 0; seed < 20; seed++) {
      final rock = generateIsland(
        seed: seed,
        width: 50,
        style: IslandStyle.moon,
      );
      final image = rock.image;
      int depth(IslandPixels island) {
        var deepest = 0;
        for (var y = 0; y < island.image.height; y++) {
          for (var x = 0; x < island.image.width; x++) {
            if (island.image.at(x, y) != 0) deepest = y;
          }
        }
        return deepest - island.surfaceY;
      }

      // A chunky rock: at least half as deep as it is wide.
      expect(depth(rock), greaterThan(25), reason: 'seed $seed');
      // Lit from one side and shaded on the other: most of the crust's
      // tones show.
      final tones = image.pixels.where(moonIslands.soil.contains).toSet();
      expect(tones.length, greaterThanOrEqualTo(5), reason: 'seed $seed');
      // Lumpy, not a mirrored shape: the two sides of the outline differ.
      final bottom = rock.solidBottom;
      var differ = 0;
      for (var x = 0; x < bottom.length ~/ 2; x++) {
        if ((bottom[x] - bottom[bottom.length - 1 - x]).abs() > 1) differ++;
      }
      expect(differ, greaterThan(3), reason: 'seed $seed');
      // The lit upper left is lighter than the shaded lower right.
      double mean(Iterable<int> colors) {
        var sum = 0.0;
        var n = 0;
        for (final c in colors) {
          final index = moonIslands.soil.indexOf(c);
          if (index < 0) continue;
          sum += index;
          n++;
        }
        return n == 0 ? 0 : sum / n;
      }

      final w = image.width;
      final h = image.height;
      final upperLeft = [
        for (var y = rock.surfaceY; y < rock.surfaceY + h ~/ 4; y++)
          for (var x = 0; x < w ~/ 2; x++) image.at(x, y),
      ];
      final lowerRight = [
        for (var y = rock.surfaceY + h ~/ 4; y < h; y++)
          for (var x = w ~/ 2; x < w; x++) image.at(x, y),
      ];
      expect(mean(upperLeft), lessThan(mean(lowerRight)), reason: 'seed $seed');
    }
  });

  test('islands of other worlds use their own colours', () {
    for (final (style, palette) in [
      (IslandStyle.ice, iceIslands),
      (IslandStyle.moon, moonIslands),
      (IslandStyle.fire, fireIslands),
    ]) {
      final colors = {
        palette.grassOutline,
        ...palette.grass,
        ...palette.soil,
        palette.soilOutline,
        ...palette.rock,
        palette.rockOutline,
        ...palette.root,
        for (final (petal, middle) in palette.flowers) ...[petal, middle],
      };
      var painted = 0;
      var matching = 0;
      var green = 0;
      for (var seed = 0; seed < 30; seed++) {
        final image = generateIsland(
          seed: seed,
          width: 30 + seed * 2,
          style: style,
        ).image;
        for (final pixel in image.pixels) {
          if (pixel == 0) continue;
          painted++;
          if (colors.contains(pixel)) matching++;
          if (pixelLandsIslands.grass.contains(pixel)) green++;
        }
      }
      expect(matching / painted, greaterThanOrEqualTo(0.9), reason: '$style');
      expect(green, 0, reason: 'no Pixel Lands grass in $style');
    }
  });

  test('narrow widths are widened to a minimum island', () {
    final island = generateIsland(seed: 1, width: 4);
    expect(island.image.width, greaterThanOrEqualTo(16));
  });
}
