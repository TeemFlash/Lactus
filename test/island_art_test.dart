import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game/art/moon_objects.dart';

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

  test('ice and fire keep the shape of a seed and change its look', () {
    for (var seed = 0; seed < 20; seed++) {
      final home = generateIsland(seed: seed, width: 50);
      for (final style in [IslandStyle.ice, IslandStyle.fire]) {
        final island = generateIsland(seed: seed, width: 50, style: style);
        final where = '${style.name} seed $seed';
        expect(island.surfaceY, home.surfaceY, reason: where);
        expect(island.originX, home.originX, reason: where);
        expect(island.solidBottom, home.solidBottom, reason: where);
        expect(island.image.width, home.image.width, reason: where);
        // The body under the middle is solid in every style.
        for (var y = island.surfaceY + 1; y < island.surfaceY + 6; y++) {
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
        expect(
          island.solidTop[island.originX],
          style == IslandStyle.moon ? lessThan(18) : 0,
          reason: where,
        );
        expect(island.solidBottom[island.originX], greaterThan(4));
        for (var x = 0; x < island.solidTop.length; x++) {
          final top = island.solidTop[x];
          if (top < 0) continue;
          expect(island.solidBottom[x], greaterThanOrEqualTo(top));
          // The outline is painted where it starts.
          final scale = island.scale;
          var painted = 0;
          for (var i = 0; i < scale * scale; i++) {
            final px = x * scale + i % scale;
            final py = (island.surfaceY + top) * scale + i ~/ scale;
            if (island.image.at(px, py) != 0) painted++;
          }
          expect(painted, greaterThan(0));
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

  test('nothing over the Moon has a level top', () {
    final painted = <MoonObject, Set<int>>{};
    for (var seed = 0; seed < 40; seed++) {
      for (final width in [43, 60, 88]) {
        final object = moonObjectOf(seed);
        final art = generateIsland(
          seed: seed,
          width: width,
          style: IslandStyle.moon,
        );
        final where = '${object.name} seed $seed width $width';
        final body = [
          for (var x = 0; x < art.solidTop.length; x++)
            if (art.solidTop[x] >= 0) x,
        ];
        // One piece, as wide as the game takes it to be.
        expect(body.length, body.last - body.first + 1, reason: where);
        expect(body.length, inInclusiveRange(width - 4, width + 2));
        final tops = [for (final x in body) art.solidTop[x]];
        expect(tops.reduce(math.min), 0, reason: where);
        // It rises and falls, with no long flat run anywhere.
        expect(tops.reduce(math.max), greaterThan(width * 0.08));
        var run = 1;
        var longest = 1;
        for (var i = 1; i < tops.length; i++) {
          run = tops[i] == tops[i - 1] ? run + 1 : 1;
          longest = math.max(longest, run);
        }
        expect(longest, lessThan(width * 0.4), reason: where);
        for (final x in body) {
          expect(art.solidBottom[x], lessThan(width * 0.62), reason: where);
        }
        painted.putIfAbsent(object, () => {}).addAll(art.image.pixels);
      }
    }
    expect(painted.keys.toSet(), MoonObject.values.toSet());
    for (final MapEntry(key: object, value: colors) in painted.entries) {
      expect(colors.length, greaterThan(20), reason: object.name);
    }
  });

  test('islands of other worlds use their own colours', () {
    for (final (style, palette) in [
      (IslandStyle.ice, iceIslands),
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
