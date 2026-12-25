import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game/art/myth_ground.dart';
import 'package:hoop_flick/game/art/myth_islands.dart';
import 'package:hoop_flick/game/art/myth_skies.dart';

void main() {
  final styles = IslandStyle.values.where((s) => islandProps(s) != null);

  testWidgets('every layer of the worlds of myth is on the art grid', (
    tester,
  ) async {
    await tester.runAsync(() async {
      var layers = 0;
      final art = await MythArt.load((path) async {
        final codec = await instantiateImageCodec(File(path).readAsBytesSync());
        final image = (await codec.getNextFrame()).image;
        if (RegExp('_(sky|far|land|mist|near).png').hasMatch(path)) {
          layers++;
          // These go all the way round.
          final round = RegExp('sands_|olympus_|asgard_').hasMatch(path)
              ? 4
              : RegExp('helheim_|niflheim_|muspelheim_').hasMatch(path)
              ? 2
              : 1;
          expect(image.width, 270 * round, reason: path);
          expect(
            image.height,
            lessThanOrEqualTo(round > 1 ? 640 : 540),
            reason: path,
          );
        }
        return image;
      });
      expect(layers, 37);
      expect(art['wheel'].width, 172 * 6);
      art.dispose();
    });
  });

  test('the hill of a world of myth fills the ground below its turf', () {
    final tops = [for (var x = 0; x < 270; x++) mythGroundRoom + x ~/ 40];
    for (final style in styles) {
      final hill = mythGround(height: 200, tops: tops, style: style);
      for (var x = 0; x < 270; x++) {
        for (var y = tops[x]; y < 200; y++) {
          expect(hill.at(x, y) >>> 24, 255, reason: '$style $x $y');
        }
      }
    }
    expect(styles, hasLength(8));
  });

  test('nothing stands where the ball starts', () {
    final tops = List.filled(270, mythGroundRoom);
    for (final style in styles) {
      final hill = mythGround(height: 120, tops: tops, style: style);
      for (var x = 80; x <= 122; x++) {
        for (var y = 0; y < mythGroundRoom; y++) {
          expect(hill.at(x, y), 0, reason: '$style $x $y');
        }
      }
    }
  });
}
