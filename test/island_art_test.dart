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
    for (final style in IslandStyle.values) {
      for (var seed = 0; seed < 20; seed++) {
        final a = generateIsland(seed: seed, width: 60, style: style);
        final b = generateIsland(seed: seed, width: 60, style: style);
        expect(same(a.image, b.image), isTrue, reason: '$style $seed');
        expect(a.originX, b.originX);
        expect(a.surfaceY, b.surfaceY);
      }
    }
  });

  test('different seeds draw different islands', () {
    for (final style in IslandStyle.values) {
      final islands = [
        for (var seed = 0; seed < 12; seed++)
          generateIsland(seed: seed * 7919 + 3, width: 60, style: style).image,
      ];
      for (var i = 0; i < islands.length; i++) {
        for (var j = i + 1; j < islands.length; j++) {
          expect(same(islands[i], islands[j]), isFalse, reason: '$style $i $j');
        }
      }
    }
  });

  test('the walkable top spans the island at its surface row', () {
    for (final style in IslandStyle.values) {
      for (var width = 16; width <= 90; width += 7) {
        for (var seed = 0; seed < 8; seed++) {
          final island = generateIsland(seed: seed, width: width, style: style);
          final image = island.image;
          final where = '$style width $width seed $seed';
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

  test('narrow widths are widened to a minimum island', () {
    final island = generateIsland(seed: 1, width: 4);
    expect(island.image.width, greaterThanOrEqualTo(16));
  });
}
