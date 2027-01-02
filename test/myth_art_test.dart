import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/art/fire_sky.dart';
import 'package:hoop_flick/game/art/ice_sky.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game/art/moon_around.dart';
import 'package:hoop_flick/game/art/myth_ground.dart';
import 'package:hoop_flick/game/art/myth_islands.dart';
import 'package:hoop_flick/game/art/myth_skies.dart';
import 'package:hoop_flick/game/art/world_skies.dart';
import 'package:hoop_flick/game_core/worlds.dart';

void main() {
  final styles = IslandStyle.values.where((s) => islandProps(s) != null);

  Future<Image> read(String path) async {
    final codec = await instantiateImageCodec(File(path).readAsBytesSync());
    return (await codec.getNextFrame()).image;
  }

  testWidgets('every layer of the worlds of myth is on the art grid', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final art = await MythArt.load(read);
      for (final MapEntry(key: world, value: layers)
          in MythArt.layers.entries) {
        expect(art.has(world), isFalse);
        // The one before it is not needed any more.
        art
          ..beginFrame()
          ..beginFrame();
        await art.want(world);
        expect(art.has(world), isTrue);
        for (final layer in layers) {
          final image = art['${world}_$layer'];
          // They go all the way round.
          expect(image.width, 1080);
          expect(image.height, lessThanOrEqualTo(640), reason: world);
        }
      }
      expect(art['wheel'].width, 172 * 6);
      // Only the last few worlds stay in memory.
      expect([
        for (final world in MythArt.layers.keys)
          if (art.has(world)) world,
      ], MythArt.layers.keys.skip(MythArt.layers.length - MythArt.kept));
      art.dispose();
    });
  });

  testWidgets('worlds that are all needed at once are loaded only once', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final art = await MythArt.load(read);
      // The purple realm, the city above it and four portals over that.
      final needed = MythArt.layers.keys.take(MythArt.kept + 2).toList();
      for (final world in needed) {
        await art.want(world);
      }
      final loads = art.loads;
      for (var frame = 0; frame < 20; frame++) {
        art.beginFrame();
        for (final world in needed) {
          final there = art.want(world);
          expect(art.has(world), isTrue, reason: '$world in frame $frame');
          await there;
        }
      }
      expect(art.loads, loads);
      // Once they are not needed, only the last few stay.
      art
        ..beginFrame()
        ..beginFrame();
      await art.want(needed.last);
      expect(needed.where(art.has), hasLength(MythArt.kept));
      art.dispose();
    });
  });

  testWidgets('pictures that would not load are tried again', (tester) async {
    await tester.runAsync(() async {
      var broken = false;
      final art = await MythArt.load(
        (path) => broken ? throw StateError('no memory') : read(path),
      );
      broken = true;
      await art.want('alfheim');
      expect(art.has('alfheim'), isFalse);
      broken = false;
      final loads = art.loads;
      // Not at once: that would only make things worse.
      art.beginFrame();
      await art.want('alfheim');
      expect(art.loads, loads);
      for (var i = 0; i < MythArt.retryAfter; i++) {
        art.beginFrame();
      }
      await art.want('alfheim');
      expect(art.has('alfheim'), isTrue);
      art.dispose();
    });
  });

  test('every world of myth and every realm has its pictures', () {
    for (final world in WorldId.values.where((world) => world.isMyth)) {
      final sky = MythSky.of(world)!;
      expect(MythArt.layers[sky.pictures]!.skip(1), sky.parallax.keys);
      expect(sky.ring, isNotNull);
    }
    for (final realm in Realm.values) {
      final sky = MythSky.ofRealm(realm);
      expect(MythArt.layers[sky.pictures]!.skip(1), sky.parallax.keys);
    }
  });

  test('one can look all the way round Ice Peak, the Moon and the Ember '
      'Lands too', () {
    for (final sky in [IceSky(), MoonAround(MoonSky()), FireSky()]) {
      expect(MythArt.layers[sky.pictures]!.skip(1), sky.parallax.keys);
      expect(sky.ring, 1080);
    }
    // Wherever one turns, a volcano is in sight.
    for (var turn = 0; turn < 1080; turn += 10) {
      expect(
        FireSky.craters.any((crater) => (crater.$1 - turn) % 1080 < 270),
        isTrue,
        reason: 'turned by $turn',
      );
    }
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
    expect(styles, hasLength(30));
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
