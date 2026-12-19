# Assets

The floating islands are generated in code (`lib/game/art/island_pixels.dart`) in the style of the Pixel Lands picture in `assets/worlds/`; see [WORLD_ART.md](../docs/WORLD_ART.md). The balls are pixel sprite sheets in `assets/images/pixel_balls/`, made by `tool/pixel_balls.py`; the three portals and their marks are in `assets/images/portals/`, made by `tool/pixel_portal.py`, and the turning Earth over the Moon is `assets/images/earth.png`, made by `tool/pixel_earth.py`. The 8-bit sound effects in `assets/audio/` are synthesized by `tool/synth_sounds.py`. Asset sources are documented in [LICENSES.md](../LICENSES.md).

## Lactus logo

[lactus-logo.png](branding/lactus-logo.png) is an unchanged 1254×1254 master PNG with alpha, created using the built-in imagegen tool. See the [exact prompt](branding/lactus-logo-prompt.txt) and the source information in [LICENSES.md](../LICENSES.md).

The mark appears in the main menu. Android legacy/adaptive icons and iOS icons were exported from it on a #252831 background. The Android foreground has a transparent background and margins for the icon mask; the iOS export has no alpha channel. The old logo is retained only for historical reference and is not included in pubspec.

## Game ball

The [image](images/basketball.png) is an original 1254×1254 PNG with a transparent background, created using the built-in imagegen tool. See the [prompt](images/basketball-prompt.txt). It is not bundled in the app: `tool/pixel_balls.py` traces it and the eight designs in `images/balls/` into 32-bit pixel sheets on the island grid. Each sheet holds 16 spin frames in three squash rows; see [BALL_ART.md](../docs/BALL_ART.md).

The visual reference was found on [Pinterest](https://www.pinterest.com/pin/1108659633313960667/). The third-party PNG is not included in the project.
