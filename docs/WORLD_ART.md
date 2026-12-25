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

The picture is fitted to the screen width with its bottom on the ground and slides down at half the camera's speed as the player climbs, so the sky feels far away. The ground layer stays locked to the world, so the ball lands on the hill exactly where it is drawn, and in the cave its floor, back wall and roof are solid too (`pixelLandsCave` and `pixelLandsRoof` in `lib/game_core/terrain.dart`; vines and lanterns are not). The walkable line of the home hill is traced in `lib/game_core/terrain.dart`; a new ground layer needs its own line there.

## Islands

The floating islands are not pictures. `lib/game/art/island_pixels.dart` generates every island from a seed, in the style of the islands in the owner's Gemini picture: a thick bumpy grass cap with lobes, a tapered soil body with a lit lower rim, hanging roots, rocks, vines, tall grass and flowers, in the same palette. Each round gets new seeds, so no two climbs look the same. One island art pixel is 1/27 of a world unit, about 1/270 of the screen width, the grid of the Gemini picture.

## Pixel Lands picture

`home.jpg` and `home_ground.webp` come from the owner's Gemini picture: the islands at the top were painted out with the surrounding sky, the hill was cut onto its own transparent layer, and the sky behind the hill was filled in.

## Ice Peak, the Moon, the Ember Lands and the Wizard Stadium

These worlds keep the island shapes of each seed and paint them in their own style (`IslandStyle` in `island_pixels.dart`): on Ice Peak a snow cap over glacier ice crossed by a lattice of bright cracks that flare white where they meet, with icicles, snowy pines and crystals; in the Ember Lands an ash-grey crust with glowing seams over dark stone, lava veins and drips, small fires and charred trees. Over the Moon the islands are ten kinds of things (`moon_objects.dart`): a sofa, a watch, a suitcase, a toaster, a town under glass, a sleeper, a telephone, a bowler hat, a snail and a croissant. They, the flag and Baron Crater are drawn at two pixels to the art pixel. The things and the Baron are built from smooth shapes that `FormPainter` (`forms.dart`) rounds off, lights from the upper left and dithers. Each paints itself at any width and marks which of its pixels are solid; flames, aerials and feet are not. None has a level top: the top row of the solid pixels is the outline the ball lands on. The seed picks the object, and the game never puts the same one twice in a row. The Wizard Stadium has no islands. A cracked island in any world gets dark zigzag cracks with a lit lip and chips missing from its underside, and breaks into 3×3 pixel blocks that fall and fade.

Their skies are drawn on the same 27-pixels-per-unit grid by `lib/game/art/sky_pixels.dart` (pure Dart, tested) and `lib/game/art/world_skies.dart`. The still layers are made once per screen size and kept as images; the moving parts are a few hundred rectangles a frame, and the northern lights are strips cut from a pre-rendered curtain in a single atlas call.

| Layer | Ice Peak | The Moon | Ember Lands |
| --- | --- | --- | --- |
| Sky | Night blue in flat bands with dithered seams, faint stars and stars that sparkle as crosses | Black to indigo with the real sky (`star_data.dart`, made by `tool/moon_stars.py`): 766 stars down to magnitude 5.6 in a stereographic projection sixty degrees wide round the Earth, which hangs on the ecliptic in Aries, sized by brightness and coloured by B-V, steady because there is no air to make them twinkle; the lines of nine constellations are thin, straight and barely there, drawn smooth rather than on the pixel grid so that they do not climb in steps; the Milky Way follows its real outlines in two dithered tones | Near black to glowing red, with long, thin cloud banks lit orange from below, wisps trailing from their ends |
| Moving | Three curtains of northern lights, each cut a strip a column from a soft curtain of rays, violet at the top through blue and teal to green over a mint hem with a glow under it, its fade dithered in eighths; the hem folds and sways, ripples brighten the rays and the rays drift along it; snow in two depths; Santa's sleigh with four reindeer and a sparkle trail every 26 seconds | Bright stars that twinkle; the Earth, turning once every 48 seconds, and a second one that drifts in for 26 seconds and runs into it; then both stop turning and 60 pieces of crust float off, tumbling slowly | A billowing column of smoke from the crater, a seamless 12-frame loop whose lumps are lit orange from below and creased in the shade, a crater glow that breathes, embers rising and ash falling; during an eruption a flash, an ash column, a lava fountain, glowing bombs with smoke trails and rivers of lava down the flanks |
| Far below | Three alpine ranges of overlapping peaks in which every pixel has a height, its distance from the sky with spurs and gullies laid over it, lit from the upper left: faces turned to the light and away with crisp ridges between, snow caps and snow streaks along the fall line with icicles where they end, streaks of bare rock and mist at the foot; and pines drooping in tiers heaped with snow; each sinks away at its own speed | The bare grey curve of the Moon (`moonGround` in `moon_ground.dart`, which also draws the hill a round starts on): a height map of rolling dust and craters of four sizes, seen at a slant and lit low from the left, with cast shadows, boulders, bootprints and wheel tracks, in ten dithered greys; Baron Crater, an original character, dances beside his crashed teapot rocket, 16 frames at 8 a second (`castaway.dart`); the flag of Kazakhstan (sky blue with the gold sun, eagle and ornament) on a pole, which sinks away too | A volcano whose flanks are streaked with ribs and gullies running down from the summit, lit on the left, with lava running down them, cooling as it goes and warming the rock beside it, over far dark peaks with ribs and a glowing rim; it sinks away too |
| In front | Nothing | Nothing | The rising lava: a heat glow, a wavy bright surface, bubbles that pop and a molten body with rafts of crust that flows sideways |
| On the way in | Frost creeps in from the edges and later melts from the middle | A star iris closes on the portal and opens around the ball | Tongues of flame lick up from the bottom and later fall back |

The Earth (`assets/images/earth.png`) is drawn by `tool/pixel_earth.py`: 120 frames of 84-pixel planet in 88×88 cells, 12 columns. The coastlines are a 512×256 mask from Natural Earth's public domain 1:110m land polygons (`tool/data/earth_land.png`, rebuilt with `--mask-from`). Land is coloured by latitude (forest, desert, tundra, ice), the clouds come from layered noise with dithered edges, the day side is lit from the upper left like the rest of the game, and the night side shows city lights. It stays put in the upper right while the ball climbs, as a far away planet would. The same script draws the other Earth (`other_earth.png`, 66 pixels across, mirrored coastlines, its own colours, turning the other way) and the impact between them (`impact.png`, 200×160: 20 frames of the crash, played once, then a 24-frame loop of the seam of lava and its cracks) and the pieces of crust (`shards.png`, 14 kinds in 16 steps of a turn).

The Wizard Stadium is the one world on its side, and the one that is a picture: `assets/worlds/stadium.jpg` (1344×756) is the owner's own picture, the very file, with nothing in it changed (`StadiumPicture`, `lib/game/stadium_picture.dart`), 75.6 picture pixels per world unit. Its interface, flags and scoreboard stay as painted. Its five wizards and four balls come alive: `assets/images/wizards.png` (four 85×69 frames in five rows) holds them, cut from the picture, with scarves that flutter from frame to frame, and `assets/images/stadium_gaps.png` is what was behind them and the balls, laid over their painted selves at (424, 208). `assets/images/stadium_balls.png` has four frames of the winged ball and the spiked one, in 56×40 cells; the red ones use the sheet of the player's (`arena.png`). The five wizards, the winged ball and a spiked one start exactly where they are painted (`SkyMatch` in `lib/game_core/match.dart`); the other players of the match look like one of the five, and the rings are where `ringsOf` has them. The picture is always shown whole: on phones longer than 16:9 the stands go on past both sides, mirrored and sinking into shadow, with `assets/images/stadium_edges.png` in place of the interface there. The wizards tilt as they fly and trail sparkles from the straw, with a bar of their team's colour under the broom; one that winds up gets a "!" while a ring closes on its target, and a dazed one reels under turning stars. An arrow and a ring of light mark what the next drag throws. A spiral of deep blue with gold and mint sparks winds in over the screen on the way in.

The ball and the portals are drawn on the same grid: 27 art pixels per world unit, scaled up without smoothing, so the ball's pixels line up with the islands'. The ball rests exactly on the grass line of the island under it, and it turns as it rolls. `tool/pixel_portal.py` draws one portal per destination, each with 12 loop frames of a three-armed dithered swirl with a bright rim, a running glint, sparks and motes, plus 6 opening frames, in 56×56 cells: green and gold for home, ice blue for Ice Peak, violet with stars for the Moon, orange and red for the Ember Lands, teal turning to gold for the Wizard Stadium. An 11×11 mark bobs above each one: a house, a snowflake, a crescent, a flame or a goal ring on a pole. Flying in plays the transition of the destination: the 12-column block wipe in the Pixel Lands colours on the way home, frost to Ice Peak, the star iris to the Moon, flames to the Ember Lands, a winding spell to the Wizard Stadium. The world changes while the screen is covered and the ball comes out over the island it jumped from.

## The worlds of myth

![The eight worlds of myth](screenshots/myth_worlds.png)

Olympus, Asgard, Atlantis, the Underworld, the Sands of Ra, the Sky of Tengri, the Land of Spirits and the City of the Sun follow old myths, not any film or game. Their scenery comes from a painted sheet supplied by the owner. `python3 tool/pixel_myths.py <sheet>` takes the islands, ball and score out of it, cuts each scene into layers and puts them on the art grid of the home world (270 pixels across, small palettes, dark rims). The layers and the moving things are in `assets/worlds/myth/`; everything else is drawn in code on the same grid, without dithering.

The painted sheet is not true to the sources everywhere, so `tool/myth_monuments.py`, which the first tool runs at its end, redraws the landmarks:

| World | What the drawing follows |
| --- | --- |
| Olympus | A temple with columns all round and a low gable, on a mountain above the clouds; the eagles and the bolts of Zeus; Pegasus |
| Asgard | The Eddas: a city of gold; the rainbow as the bridge of the gods; a hall roofed with shields, with many doors and an eagle over it; two ravens; Ratatoskr on the trunk of the world tree. The runes on the islands are real ones |
| Atlantis | Plato's *Critias*: rings of wall in bronze, tin and orichalcum, a silver temple with gold pinnacles, a golden Poseidon with dolphins |
| Underworld | The palace of Hades, Cerberus with a snake for a tail, black poplars, asphodel, Charon's boat; Greek grave stones |
| Sky of Tengri | The tree of life with Samruk's golden egg on top and a serpent below; round-domed Kazakh yurts; a golden eagle, not a bald one |
| Land of Spirits | Fuji's wide cone, a five-storey pagoda with its spire, a rope with paper streamers on the gate, the real seas and craters of the Moon; lanterns float on the water, and the flames in the air are souls |
| City of the Sun | The Mexica, not the Maya: the Great Temple with two stairs and the shrines of Tlaloc (blue) and Huitzilopochtli (red), Popocatépetl and Iztaccíhuatl behind; the Sun Stone with its four past suns, 20 day signs and two fire serpents |

The Sands of Ra have a picture of their own, also from the owner. `python3 tool/pixel_egypt.py <picture>` brings it onto the grid with one palette of 64 colours and cuts it into sky, pyramids, town with the river, and near bank. It fills in what the layers and the boats hid, so that the layers can move apart and the boats can sail.

![Egypt all the way round](screenshots/egypt_panorama.png)

Olympus is made the same way from the owner's third picture: `python3 tool/pixel_olympus.py <picture>`. The picture is tall and narrow, so the tool draws on what it leaves out: the long side of the temple and the rock below it, the sun, a second temple far off, terraces that rise out of the clouds elsewhere, and clouds that meet on the far side. The bank of cloud nearest the player drifts by itself (`drift` in `OlympusSky`). What these tools share is in `tool/panorama.py`.

![Olympus all the way round](screenshots/olympus_panorama.png)

Asgard is the third one: `python3 tool/pixel_asgard.py <picture>`. At the edges of the picture the city goes on in a mirror image and sinks into mist, which the tool rolls out all the way round in the picture's colours. The hall of the slain and the world tree are kept from the first Asgard, in `tool/asgard_hall.png` and `tool/asgard_tree.png`. The mist in front is a layer of its own and drifts.

![Asgard all the way round](screenshots/asgard_panorama.png)

The climb to it goes through other realms of the world tree, whose trunk stands in each of them. `python3 tool/pixel_realms.py <picture>` makes them from the clouds, mist, towers and falls of the same picture in other colours, 540 columns once round. Helheim has the hall of Hel, three roots and the gold-roofed bridge over Gjoll; Niflheim ice towers and the eyes of Nidhogg by the root; Muspelheim a volcano and Surt with his burning sword. `Realm` in `worlds.dart` lists them from the roots up, with their rules; `RealmSky` in `myth_skies.dart` moves them. To add one: a `Realm`, its island style in `islandStyleOf`, its three pictures, a `RealmSky` and a name in `realmName`.

![The realms below Asgard](screenshots/realms.png)

Its layers are 1080 columns wide and join up with themselves: `MythSky.ring` says so, `SkyFrame.turn` turns them, and `MythSky.around` places what moves among them. The picture is the first quarter; the tool builds the rest from its pieces, with dunes, the Sphinx, and on the horizon the step pyramid of Saqqara and the Red and the Bent Pyramid of Dahshur. `ui/look_around.dart` is the view that a finger turns.

| File in `lib/game/art/` | What it draws |
| --- | --- |
| `myth_skies.dart` | `MythArt` loads the pictures; `MythSky.of(world)` stacks the layers, which sink away at their own speeds, and moves things among them |
| `myth_islands.dart` | The palette of each island style, its masonry (earth, boulders or brick), turf or slab, props, carvings and hanging things |
| `myth_ground.dart` | The hill a round starts on: turf, earth with pockets of stone, ore, and lit hollows |
| `myth_looks.dart` | `MythLook`: dust, ink, interface colours and the tiles that cover the screen on the way in |

The wind of Asgard is drawn as streaks as long as it is strong, and the dark of the Underworld as a shade with holes of light round the ball, the islands and the portals. To add a world: a `WorldId` with its `WorldRules`, an `IslandStyle` with palette and props, a `MythSky` with its layers in `assets/worlds/myth/`, a `MythLook`, a `WorldMenuTheme`, a `worldCard` and a mark in `tool/pixel_portal.py`.
