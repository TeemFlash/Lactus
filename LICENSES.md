# Licenses and Asset Sources

## M0 assets

The floating islands are generated in code in the style of the owner's Pixel Lands picture (see Pixel Lands). The balls and the portals are pixel sprites made from the project's own images or drawn by scripts (see Pixel sprites). Ice Peak, the Moon and the Ember Lands are drawn in code; the Earth over the Moon uses Natural Earth coastlines (see Ice Peak and the Moon, and Ember Lands). Player portraits and the synthesized sound effects are listed below; no music has been added. Android and iOS app icons are exported from the Lactus logo described below. The splash screen still uses the Flutter template (BSD 3-Clause); replacing it is planned for M8. The app uses the platform's default font, plus one bundled pixel font for the score (see Fonts). The original game's name, icon, graphics, interface assets, and audio are not used.

When adding an asset, record its local path, creator, source URL, exact license, and required attribution. A publicly accessible file is not a substitute for permission to use it.

## Lactus logo

- `assets/branding/lactus-logo.png`: an original 1254×1254 PNG with a transparent background, created for Lactus using the built-in imagegen tool. The mark combines the letter L and a basketball.
- Exact prompt: `assets/branding/lactus-logo-prompt.txt`. The master was copied without changes. No third-party logos or images were supplied to the generator; no CC0 claim is made.
- Android legacy/adaptive icons and the iOS AppIcon were exported by resizing the master. The icon background is #252831. The Android foreground is transparent with safe margins; the iOS icon has no alpha channel.
- The previous `hoopflick-logo.png` and its prompt are retained for historical reference and are not included in the build.

## Realistic basketball

- File: `assets/images/basketball.png`, a 1254×1254 PNG with alpha; an original output from the built-in imagegen tool, without logos or text. It is no longer bundled in the app: it is the master the classic pixel ball is drawn from.
- Exact prompt: `assets/images/basketball-prompt.txt`. The generator's output was copied without changes.
- Visual reference: a [Pinterest pin](https://www.pinterest.com/pin/1108659633313960667/) linking to [Pngtree](https://pngtree.com/freepng/classic-orange-textured-leather-basketball-sphere_24619011.html). The Pngtree image was neither downloaded nor included: permission to use it in the game has not been established. See the [source license](https://pngtree.com/content-license-agreement).
- The generated image is not claimed to be CC0 or attributed to a third-party artist.

## Fonts

Bundled in `assets/fonts/` with its license text beside it.

- Press Start 2P (`PressStart2P-Regular.ttf`): SIL Open Font License 1.1, see `PressStart2P-OFL.txt`.

## Pixel Lands

- `assets/worlds/home.jpg` and `assets/worlds/home_ground.webp`: the Pixel Lands sky and its hill, from a picture generated with Google Gemini by the project owner from their own prompt and supplied for use in the game. Resized to 1080×1920; the floating islands were painted out with the surrounding sky, and the hill was cut onto a separate transparent layer with the sky behind it filled in. See `docs/WORLD_ART.md`.
- `assets/worlds/stadium.jpg`: the Wizard Stadium, a picture the project owner supplied for use in the game, unchanged. `assets/images/wizards.png` (its wizards), `assets/images/stadium_balls.png` (its winged and spiked balls), `assets/images/stadium_gaps.png` and `assets/images/stadium_edges.png` (what is behind them and behind the painted interface) are made from it. The picture shows names, emblems, a castle and an interface that resemble works of others; the project holds no licence for those.
- The floating islands are generated in code by `lib/game/art/island_pixels.dart`, imitating the style and palette of the islands in that picture. No pixels of the picture are copied into them.
- The scenery in `assets/worlds/myth/` has three sources. Atlantis, the Underworld, the Sky of Tengri, the Land of Spirits, the City of the Sun, the eight realms below Asgard, Ice Peak, the Ember Lands and the panorama of the Moon are original 3D scenes built out of plain geometry by the scripts in `tool/scenes` (Blender is only the tool; no models, textures or pictures of others are used). Olympus, Asgard and the Sands of Ra are made by `tool/pixel_olympus.py`, `tool/pixel_asgard.py` and `tool/pixel_egypt.py` from three pictures supplied by the project owner. The things that move in the worlds of myth come from `tool/pixel_myths.py` and `tool/myth_monuments.py`, in part from a painted sheet supplied by the owner. The islands, ground and effects are original pixel art drawn in code by `lib/game/art/myth_*.dart`. The themes are public-domain mythology.

The block transition is drawn in code. The Rail Rush and Comic Verse worlds were removed from the build; their code-drawn art remains in the git history.

## Ice Peak and the Moon

- The scenery of Ice Peak and the panorama of the Moon are our own 3D scenes (`tool/scenes/ice.py`, `tool/scenes/moon.py`). The rest is drawn in code from the project's own palettes: the snowy and lunar islands (`lib/game/art/island_pixels.dart`), the northern lights, snow, sleigh and lunar horizon (`lib/game/art/ice_sky.dart`, `lib/game/art/sky_pixels.dart` and `lib/game/art/world_skies.dart`), and the frost and star iris transitions (`lib/game/world_art.dart`). They are genre settings, not copies of any film, game or photograph.
- `assets/images/earth.png`: the turning Earth, 120 frames of 32-bit pixel art drawn by `tool/pixel_earth.py`. The clouds, lighting, city lights and colours are generated by the script. The coastlines come from `tool/data/earth_land.png`, a 512×256 land mask the script rasterises from Natural Earth's 1:110m land polygons (`ne_110m_land`). Natural Earth data is in the public domain: no permission is needed and crediting the authors is unnecessary ([terms of use](https://www.naturalearthdata.com/about/terms-of-use/)). Made with Natural Earth.

- `assets/images/other_earth.png`, `assets/images/impact.png` and `assets/images/shards.png`: a second, imagined Earth, its collision with ours and the pieces flung off, drawn by the same script from the same land mask, mirrored.
- The objects over the Moon (`lib/game/art/moon_objects.dart`) and Baron Crater with his teapot rocket (`lib/game/art/castaway.dart`) are original designs of this project, drawn in code. They depict no real people, machines or brands and no characters of others.
- `lib/game/art/star_data.dart` and `assets/worlds/myth/moon_sky.png`: the stars, constellation lines and Milky Way over the Moon, projected by `tool/moon_stars.py` and `tool/scenes/stars.py` from the data files of [d3-celestial](https://github.com/ofrohn/d3-celestial) (Hipparcos stars, constellation figures and Milky Way outlines), copyright (c) 2015 Olaf Frohn, BSD 3-Clause; the full text is in `tool/data/d3-celestial-LICENSE.txt`.

## Ember Lands

- The scenery is our own 3D scene (`tool/scenes/fire.py`). The rest is drawn in code from the project's own palette: the dark stone islands with lava veins, drips and small fires (`lib/game/art/island_pixels.dart`), the smoke, eruptions, embers and the rising lava (`lib/game/art/fire_sky.dart` and `lib/game/art/sky_pixels.dart`), and the flame transition (`lib/game/world_art.dart`). It is a generic volcanic fantasy setting: no names, places, characters or designs from any film, book or game are used.

## Pixel sprites

- `assets/images/pixel_balls/*.png`: ten sprite sheets (16 spin frames × 3 squash rows), their menu icons and `golden_wings.png`, made by `tool/pixel_balls.py`. Nine are traced from the project's own ball images (`assets/images/basketball.png` and `assets/images/balls/*.png`): the script reads the panel colours and seams, then redraws them as shaded pixel art with a small palette. The tenth, Winged, is an original golden ball with feathered wings drawn entirely by the script; it is not based on any film, book or game prop. `arena.png`, the red ball of the Wizard Stadium, is drawn by the script too, after the red balls in the owner's picture.
- `assets/images/portals/*_mark.png` (a house, a snowflake, a crescent, a flame, a goal ring, a bolt, a rune, a trident, a skull, an ankh, a sun, a gate and a pyramid): the signs above the portals, drawn entirely by `tool/pixel_portal.py`. The portals themselves, rings of fire and sparks with a small view of the world beyond, are drawn in code (`lib/game/art/spark_portal.dart`).

## Dependency code

- Flutter: [BSD 3-Clause, official license file](https://github.com/flutter/flutter/blob/master/LICENSE).
- Flame: [MIT, official license file](https://github.com/flame-engine/flame/blob/main/LICENSE).

The complete dependency list and versions are recorded in `pubspec.lock` after package resolution. Dependencies may have their own license notices. Flutter provides `LicenseRegistry` and `showLicensePage` to display registered licenses; access to that page should be added when implementing settings. This document does not claim that such a screen has already been implemented.

This file does not set a license for the Lactus application code. Its distribution terms are determined by the rights holder.

## Menus, court, and sounds

- `assets/backgrounds/court.png`: an original image of an empty basketball court, created from a text prompt using the built-in imagegen tool. The master was copied without changes. Prompt and generation mode: `assets/backgrounds/court-prompt.txt`. No CC0 claim is made; it contains no NBA logos or third-party photographs.
- `assets/audio/land.wav`, `coin.wav`, `perfect.wav` and `warp.wav`: original 8-bit effects synthesized from square waves by `tool/synth_sounds.py`; no recordings are used. Details and checksums: [AUDIO_SOURCES.md](docs/AUDIO_SOURCES.md). The earlier CC0 Freesound recordings of a swish and a rim were removed with the hoops.
- Menu icons: Material Icons, bundled with Flutter, [Apache License 2.0](https://github.com/google/material-design-icons/blob/master/LICENSE).
- `material_ui`, `shared_preferences`, `image_picker`, `path_provider`: official Flutter packages under BSD 3-Clause; their licenses are included in the app package. `flame_audio`: MIT; `audioplayers`: MIT. Exact versions and transitive dependencies are listed in `pubspec.lock`.
- User photos are selected through the system gallery and copied only to the app's local storage. Backgrounds do not use the network or a cloud service.

## Additional ball designs and NBA portraits

- `assets/images/balls/*.png`: eight separate original images created for HoopFlick using imagegen. They are not bundled in the app; they are the masters for the pixel balls. Prompts, source masters, and visual references: [BALL_ART.md](docs/BALL_ART.md). Third-party images of collectible basketballs are not included.
- `assets/players/*.jpg`: six real player portraits, including Shaquille O’Neal and Dirk Nowitzki (Keith Allison, CC BY-SA 2.0). Every source, creator, and license is listed in [LICENSES.txt](assets/players/LICENSES.txt), also available through “Photo credits” on the Challenges screen. Licenses are CC BY, CC BY-SA, or public domain, depending on the photograph. The two new portraits use existing 500 px-wide Commons thumbnails; their sources and SHA-256 hashes are included in the attribution. Cropping and the opacity gradient used when displaying them are identified as adaptations; CC BY-SA 2.0 remains applicable to the relevant photographs and their adaptations. Challenge rules were designed for the game, inspired by well-known achievements. They are neither quotes from the players nor an official NBA product. See [NBA_CHALLENGES.md](docs/NBA_CHALLENGES.md).
