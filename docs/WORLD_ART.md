# World pictures

A world can use a painted picture instead of its code-drawn backdrop. Put the files in `assets/worlds/`; the game picks them up on start. A world without a picture falls back to the code art in `lib/game/art/`.

| World | Start picture | Optional ground layer | Optional endless tile |
| --- | --- | --- | --- |
| Pixel Lands (home) | `home.jpg` (in the game) | `home_ground.webp` (in the game) | `home_tile.jpg` |
| Ice Peak | none: drawn in code | none | none |
| The Moon | none: drawn in code | none | none |
| Ember Lands | none: drawn in code | none | none |

Ice Peak, the Moon and the Ember Lands have no pictures: their skies are drawn in code (see below). Rail Rush and Comic Verse were switched off; their code art is in the git history.

## What the pictures must look like

- Portrait 9:16, at least 1080×1920, JPEG.
- **Start picture**: the sky of the world. The bottom of the image is where the round starts; the top fades into open sky (or, for a tile, matches the tile's bottom edge). Leave out floating islands: the game generates those itself.
- **Ground layer** (optional): the land the ball starts on, cut out of the same picture: a WebP with transparency above the land, as wide as the start picture and lined up with its bottom. Without it, the ground is painted into the start picture and moves with the sky.
- **Tile** (optional): a seamless vertical strip whose top edge continues its own bottom edge. It repeats above the start picture forever while the player climbs. Without a tile, the sky continues in the average color of the start picture's top row and slowly gets darker.
- Keep the middle of the picture calm: islands, ball and portals are drawn on top.
- No text, logos, characters or people.

## How it moves

The picture is fitted to the screen width with its bottom on the ground and slides down at half the camera's speed as the player climbs, so the sky feels far away. The ground layer stays locked to the world, so the ball lands on the hill exactly where it is drawn. The walkable line of the home hill is traced in `lib/game_core/terrain.dart`; a new ground layer needs its own line there.

## Islands

The floating islands are not pictures. `lib/game/art/island_pixels.dart` generates every island from a seed, in the style of the islands in the owner's Gemini picture: a thick bumpy grass cap with lobes, a tapered soil body with a lit lower rim, hanging roots, rocks, vines, tall grass and flowers, in the same palette. Each round gets new seeds, so no two climbs look the same. One island art pixel is 1/27 of a world unit, about 1/270 of the screen width, the grid of the Gemini picture.

## Pixel Lands picture

`home.jpg` and `home_ground.webp` come from the owner's Gemini picture: the islands at the top were painted out with the surrounding sky, the hill was cut onto its own transparent layer, and the sky behind the hill was filled in.

## Ice Peak, the Moon, the Ember Lands and the Wizard Castle

These worlds keep the island shapes of each seed and paint them in their own style (`IslandStyle` in `island_pixels.dart`): on Ice Peak a snow cap over faceted glacier ice with cracks and icicles, snowy pines and crystals; on the Moon meteorites instead of islands: the same walkable top over a deep, lumpy, half-round rock of brown-grey stone with craters and iron flecks, lit from the upper left, still glowing on the lower right where it burned on the way in (a hot rim, glowing cracks and sparks trailing off it); in the Ember Lands an ash-grey crust with glowing seams over dark stone, lava veins and drips, small fires and charred trees; in the Wizard Castle a landing of dressed stone blocks with gold inlay over a flight of steps that runs down beneath it, balusters and a hanging lantern. A cracked island in any world gets dark zigzag cracks with a lit lip and chips missing from its underside, and breaks into 3×3 pixel blocks that fall and fade.

Their skies are drawn on the same 27-pixels-per-unit grid by `lib/game/art/sky_pixels.dart` (pure Dart, tested) and `lib/game/art/world_skies.dart`. The still layers are made once per screen size and kept as images; the moving parts are a few hundred rectangles a frame.

| Layer | Ice Peak | The Moon | Ember Lands |
| --- | --- | --- | --- |
| Sky | Night blue in flat bands with dithered seams, faint stars | Black to indigo, the Milky Way in a dithered diagonal band, dim stars | Near black to glowing red, with ragged ash clouds lit from below |
| Moving | Three curtains of northern lights drawn a pixel column at a time, violet at the top through blue and teal to a bright green and mint hem, with folds; snow in two depths; Santa's sleigh with four reindeer and a sparkle trail every 26 seconds | Bright stars that twinkle; the Earth, turning once every 48 seconds | A plume of smoke from the crater, a crater glow that breathes, embers rising and ash falling; during an eruption a flash, an ash column, a lava fountain, glowing bombs with smoke trails and rivers of lava down the flanks |
| Far below | Three alpine ranges of jagged overlapping peaks (lit, half-lit and shaded faces, snow caps, gullies, strata, haze at the foot) and a pine forest, each sinking away at its own speed | The grey curve of the Moon with craters and the flag of Kazakhstan (sky blue with the gold sun, eagle and ornament) on a pole with its shadow and bootprints, which sinks away too | A volcano with gullies fanning out from the summit and lava running down its flanks, cooling as it goes, over far dark peaks; it sinks away too |
| In front | Nothing | Nothing | The rising lava: a heat glow, a wavy bright surface, bubbles that pop and a molten body with rafts of crust that flows sideways |
| On the way in | Frost creeps in from the edges and later melts from the middle | A star iris closes on the portal and opens around the ball | Tongues of flame lick up from the bottom and later fall back |

The Earth (`assets/images/earth.png`) is drawn by `tool/pixel_earth.py`: 120 frames of 84-pixel planet in 88×88 cells, 12 columns. The coastlines are a 512×256 mask from Natural Earth's public domain 1:110m land polygons (`tool/data/earth_land.png`, rebuilt with `--mask-from`). Land is coloured by latitude (forest, desert, tundra, ice), the clouds come from layered noise with dithered edges, the day side is lit from the upper left like the rest of the game, and the night side shows city lights. It stays put in the upper right while the ball climbs, as a far away planet would.

The Wizard Castle (`lib/game/art/castle_art.dart`) is an original fairy-tale castle: a tile of the hall wall that repeats up the tower (courses of dark stone, pillars, two pointed windows with leaded panes and a shaft of moonlight, gold-framed portraits, striped banners with a star, torch brackets whose flames flicker), far staircases that wait, swing across and turn about, floating candles that bob and flicker, and dust glinting in the moonlight. Two wooden doors with iron bands close over the screen on the way in.

If a portal opens while the start hill is still on screen, the hill is drawn as snow, grey dust or dark ash in the other worlds.

## Ball and portal sprites

The ball and the portals are drawn on the same grid: 27 art pixels per world unit, scaled up without smoothing, so the ball's pixels line up with the islands'. The ball rests exactly on the grass line of the island under it, and it turns as it rolls. `tool/pixel_portal.py` draws one portal per destination, each with 12 loop frames of a three-armed dithered swirl with a bright rim, a running glint, sparks and motes, plus 6 opening frames, in 56×56 cells: green and gold for home, ice blue for Ice Peak, violet with stars for the Moon, orange and red for the Ember Lands. An 11×11 mark bobs above each one: a house, a snowflake, a crescent or a flame. Flying in plays the transition of the destination: the 12-column block wipe in the Pixel Lands colours on the way home, frost to Ice Peak, the star iris to the Moon, flames to the Ember Lands. The world changes while the screen is covered and the ball comes out over the island it jumped from.
