# World pictures

A world can use a painted picture instead of its code-drawn backdrop. Put the files in `assets/worlds/`; the game picks them up on start. A world without a picture falls back to the code art in `lib/game/art/`.

| World | Start picture | Optional ground layer | Optional endless tile |
| --- | --- | --- | --- |
| Pixel Lands (home) | `home.jpg` (in the game) | `home_ground.webp` (in the game) | `home_tile.jpg` |
| Ice Peak | none: a 3D scene, see below | none | none |
| The Moon | none: drawn in code | none | none |
| Ember Lands | none: a 3D scene, see below | none | none |

The worlds of myth have layers of their own in `assets/worlds/myth/` (see below). Rail Rush and Comic Verse were switched off; their code art is in the git history.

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

`python3 tool/pixel_home.py` carries both on all the way round: `home_sky.png` and `home_land.png` are 1080 columns wide. The first 270 are the picture; the rest is new sky, clouds, meadow, trees and bushes in its colours, nothing of it mirrored. `tool/home_places.py` draws the places one meets on the way round: a camp, a manor, the great tree with a house in it, a well, a windmill and a castle, with a balloon in the sky and snowy mountains, meadows and a wood far off, and a treasure burrow, a fossil, a mushroom cave and ores under the grass. Its ground line is the one in `terrain.dart`.

## Ice Peak, the Moon, the Ember Lands and the Wizard Stadium

These worlds keep the island shapes of each seed and paint them in their own style (`IslandStyle` in `island_pixels.dart`): on Ice Peak a snow cap over glacier ice crossed by a lattice of bright cracks that flare white where they meet, with icicles, snowy pines and crystals; in the Ember Lands an ash-grey crust with glowing seams over dark stone, lava veins and drips, small fires and charred trees. Over the Moon the islands are ten kinds of things (`moon_objects.dart`): a sofa, a watch, a suitcase, a toaster, a town under glass, a sleeper, a telephone, a bowler hat, a snail and a croissant. They, the flag and Baron Crater are drawn at two pixels to the art pixel. The things and the Baron are built from smooth shapes that `FormPainter` (`forms.dart`) rounds off, lights from the upper left and dithers. Each paints itself at any width and marks which of its pixels are solid; flames, aerials and feet are not. None has a level top: the top row of the solid pixels is the outline the ball lands on. The seed picks the object, and the game never puts the same one twice in a row. The Wizard Stadium has no islands. A cracked island in any world gets dark zigzag cracks with a lit lip and chips missing from its underside, and breaks into 3×3 pixel blocks that fall and fade.

The scenery of Ice Peak and the Ember Lands is a panorama from `tool/scenes` (see below); what moves in it is drawn in code on the same grid of 27 pixels a unit, by `ice_sky.dart` and `fire_sky.dart` in `lib/game/art/`:

- **Ice Peak**: three curtains of northern lights, cut a strip a column from a soft curtain of rays, whose hem folds and sways; snow in two depths; smoke from the chimneys, lamps on the fir, steam over the hot spring; Santa's sleigh every 26 seconds. Frost creeps in from the edges on the way in.
- **Ember Lands**: five craters, near and far. Two are awake: a column of smoke stands over each in a seamless loop, a great one over the nearest and a thinner one over the other, and, in an eruption, each throws up a fountain of lava, bombs and an ash column; geysers, embers and ash. In front rises the lava: a heat glow, a wavy bright surface, bubbles that pop and rafts of crust. Tongues of flame lick up on the way in.

The sky and ground of the Moon are drawn in code (`MoonSky` in `world_skies.dart`): the real sky (`star_data.dart`, made by `tool/moon_stars.py`; 766 stars down to magnitude 5.6 round the Earth in Aries, sized by brightness, coloured by B-V and steady, nine faint constellations, the Milky Way in two dithered tones), the turning Earth and a second one that runs into it after 26 seconds, the grey ground (`moon_ground.dart`), Baron Crater beside his teapot rocket (`castaway.dart`) and the flag of Kazakhstan. `MoonAround` shows them with the panorama of `tool/scenes/moon.py` under the whole real sky (`stars.py`), with the same Earths, flag and Baron in it. A star iris closes on the way in.

The Earth (`assets/images/earth.png`) is drawn by `tool/pixel_earth.py`: 120 frames of 84-pixel planet in 88×88 cells, 12 columns. The coastlines are a 512×256 mask from Natural Earth's public domain 1:110m land polygons (`tool/data/earth_land.png`, rebuilt with `--mask-from`). Land is coloured by latitude (forest, desert, tundra, ice), the clouds come from layered noise with dithered edges, the day side is lit from the upper left like the rest of the game, and the night side shows city lights. It stays put in the upper right while the ball climbs, as a far away planet would. The same script draws the other Earth (`other_earth.png`, 66 pixels across, mirrored coastlines, its own colours, turning the other way) and the impact between them (`impact.png`, 200×160: 20 frames of the crash, played once, then a 24-frame loop of the seam of lava and its cracks) and the pieces of crust (`shards.png`, 14 kinds in 16 steps of a turn).

The match in the Wizard Stadium is the one round on its side, and its backdrop is a picture: `assets/worlds/stadium.jpg` (1344×756) is the owner's own picture, the very file, with nothing in it changed (`StadiumPicture`, `lib/game/stadium_picture.dart`), 75.6 picture pixels per world unit. Its interface, flags and scoreboard stay as painted. Its five wizards and four balls come alive: `assets/images/wizards.png` (four 85×69 frames in five rows) holds them, cut from the picture, with scarves that flutter from frame to frame, and `assets/images/stadium_gaps.png` is what was behind them and the balls, laid over their painted selves at (424, 208). `assets/images/stadium_balls.png` has four frames of the winged ball and the spiked one, in 56×40 cells; the red ones use the sheet of the player's (`arena.png`). The five wizards, the winged ball and a spiked one start exactly where they are painted (`SkyMatch` in `lib/game_core/match.dart`); the other players of the match look like one of the five, and the rings are where `ringsOf` has them. The picture is always shown whole: on phones longer than 16:9 the stands go on past both sides, mirrored and sinking into shadow, with `assets/images/stadium_edges.png` in place of the interface there. The wizards tilt as they fly and trail sparkles from the straw, with a bar of their team's colour under the broom; one that winds up gets a "!" while a ring closes on its target, and a dazed one reels under turning stars. An arrow and a ring of light mark what the next drag throws. A spiral of deep blue with gold and mint sparks winds in over the screen on the way in.

The ball and the portals are drawn on the same grid: 27 art pixels per world unit, scaled up without smoothing, so the ball's pixels line up with the islands'. The ball rests exactly on the grass line of the island under it, and it turns as it rolls. `tool/pixel_portal.py` draws one portal per destination, each with 12 loop frames of a three-armed dithered swirl with a bright rim, a running glint, sparks and motes, plus 6 opening frames, in 56×56 cells: green and gold for home, ice blue for Ice Peak, violet with stars for the Moon, orange and red for the Ember Lands, teal turning to gold for the Wizard Stadium. An 11×11 mark bobs above each one: a house, a snowflake, a crescent, a flame or a goal ring on a pole. Flying in plays the transition of the destination: the 12-column block wipe in the Pixel Lands colours on the way home, frost to Ice Peak, the star iris to the Moon, flames to the Ember Lands, a winding spell to the Wizard Stadium. The world changes while the screen is covered and the ball comes out over the island it jumped from.

## The worlds of myth

![The eight worlds of myth](screenshots/myth_worlds.png)

Olympus, Asgard, Atlantis, the Underworld, the Sands of Ra, the Sky of Tengri, the Land of Spirits and the City of the Sun follow old myths, not any film or game. Their layers and the moving things are in `assets/worlds/myth/`, on the art grid of the home world: 270 pixels across the screen, 1080 once round, small palettes. All are scenes of our own.

### Scenes

Each script in `tool/scenes` builds a small place in Blender out of plain geometry, with the camera where the ball is. A cylindrical camera takes it all the way round, a layer at a time, and `tool/panorama.py` brings each layer onto the pixel grid.

```bash
uv venv -p 3.13 bl && uv pip install -p bl/bin/python bpy opencv-python-headless pillow
bl/bin/python tool/scenes/atlantis.py            # a few minutes on four cores
bl/bin/python tool/scenes/atlantis.py --draft --only land   # a quick look
```

`SCENES_OUT=<folder>` puts the pictures elsewhere. `moon.py` also needs `SKY=<folder>` with the d3-celestial files named in `tool/moon_stars.py`. `kit.py` holds the camera, ground, clouds and materials, `parts.py` trees, columns, people and boulders, `norse.py` what the realms of Asgard share, above all the world tree at column 206: `whole_tree`, crown and all, where there is a sky, and `hanging_roots` where there is a cave. `tales.py` holds what the other tales share and the plants and things that lie close by (`front`, `litter`).

`finish` in `kit.py` turns a render into pixel art. The render says which thing each pixel shows and how far it is; a pixel of the grid takes its colour from one thing alone, specks are dropped, and the nearer thing gets a dark rim wherever it stands before something far behind it, so that things stay apart. `thin_out` leaves out small things that would stand in front of others. Clouds are painted on the grid itself: `clouds` with `puffy` on for clouds with a body, `cloud_sea` for a sea of them. `--again` paints from the last renders without rendering anew.

### A style for every world

The owner wants every world to look like a dimension of its own, as in an animated series, so `render` takes a `style`: a function that paints the finished layer over in one manner, still on the pixel grid. Wide things (ground, sky, mountains) get the full treatment, small things stay clear. Five worlds are the yardstick of quality and have no style: Atlantis, City of the Sun, Ice Peak, Land of Spirits and Alfheim.

| Style in `kit.py` | Manner | Worlds |
| --- | --- | --- |
| `dabs` | Strokes of a brush, fine to broad | Midgard, Vanaheim, Ember Lands, the sky of Olympus |
| `paper` | Layers of cut paper | Sky of Tengri |
| `facets` | Cut ice | Niflheim |
| `neon` | Lights that bleed into the dark | Jotunheim, Svartalfheim |
| `ink` | A comic: flat tones, contours, dots | Muspelheim in burgundy; the Underworld, Asgard and the Sands of Ra, each with lines and tones of its own |
| `engraving` | An old print in strokes | Helheim |
| `clay` | Modelled, with prints of fingers | Green Hills |
| `duotone` | A theatre of shadows in one scale | Old Wood |
| `wash` | Water colours | Valley of Falls |
| `scratch` | Scratched out of black | Halls Below |
| `glass` | Coloured glass in lead; with glowing lines, cracked lava | Golden Wood, Mountain of Fire |
| `weave` | A tapestry | Plains of Riders |
| `fresco` | Paint on cracked plaster | White City |
| `charcoal` | Charcoal and one red chalk | Black Land |
| `poster` | A few inks and dots, like an old game box | Jungle Game |
| `woodblock` | A print from wood blocks | Corsair Sea |
| `knit` | Knitted wool | Winter Behind the Door |
| `mosaic` | Glazed tiles | City of Aladdin |

Pixel Lands keeps the pixel manner of the owner's picture, and the Moon stays as real as it can be.

Rules the owner set: nothing mirrored or repeated round the ring, few things with room between them, nothing on top of something else.

The first view shows columns 0 to 270, so the landmark belongs there; the rest of the ring holds the small things worth finding. What moves is drawn over it by the sky of that world: craters, lamps and chimneys are given by column and row, so move them when the scene changes.

![All the worlds, all the way round](screenshots/panoramas.png)

### Landmarks

The moving things (the whale, the winged horse, the eagle, flames, lanterns, the ferry) come from `python3 tool/pixel_myths.py <sheet>`, a painted sheet of the owner. It also writes older layers over those of the scenes; put these back from git after a run. `python3 tool/soul_flames.py` makes the green soul flame of Helheim and the violet one of the Underworld from the blue one.

What each world follows:

| World | What the drawing follows |
| --- | --- |
| Olympus | Homer and Pausanias: a Doric temple with columns all round and a low gable; Hestia's fire in a round temple; Zeus of Olympia on his throne with sceptre and Victory; the gate of clouds that the Hours keep; eagles, Pegasus |
| Asgard | The Eddas: a city of gold; the rainbow as the bridge of the gods; Valhalla roofed with shields; Heimdall's tower and horn; the world tree with Ratatoskr; Idunn's apples; Thor's hall, after the stave churches; two ravens. The runes on the islands are real ones |
| Sands of Ra | The three pyramids of Giza, a pylon with flag masts, the Nile, the Great Sphinx (nose lost, no beard), Djoser's step pyramid with six steps, Abu Simbel with its four seated kings, the Colossi of Memnon |
| Atlantis | Plato's *Critias*: rings of wall in bronze, tin and orichalcum, of white, black and red stone; a silver temple with gold pinnacles; a golden Poseidon with his sea horses |
| Underworld | Homer, Hesiod and Virgil: the palace of Hades, Cerberus with a snake for a tail, Charon's landing, the white cypress by Lethe, asphodel, Elysium, Tartarus with the burning Phlegethon, Sisyphus, Tantalus, Ixion |
| Sky of Tengri | Baiterek with Samruk's golden egg on top and the serpent Aidahar about it; Khan Tengri; round-domed Kazakh yurts; the balbals, stone men holding a cup, before their mounds; rock drawings; a golden eagle |
| Land of Spirits | Fuji's wide cone, a five-storey pagoda with its spire, a gate in the water, a path of a thousand gates with foxes, the bamboo in which the child of the Moon was found, small stone Jizo; lanterns float on the water, and the flames in the air are souls |
| City of the Sun | The Mexica, not the Maya: Tenochtitlan on its lake, the Great Temple with two stairs and the shrines of Tlaloc (blue) and Huitzilopochtli (red), the round temple of the Wind, the ball court with stone rings, floating gardens, the eagle on its cactus, Popocatépetl and Iztaccíhuatl behind; the Sun Stone with its four past suns, 20 day signs and two fire serpents |
| The realms of the world tree | Snorri and the Eddas; the head of each script in `tool/scenes` names what stands there |

The boats on the Nile (`boat_1.png` to `boat_3.png`) are cut from a picture of the owner by `tool/pixel_egypt.py`; the rest of what that tool makes is no longer used.

The climb to Asgard goes through the eight other realms of the world tree, whose trunk stands in each of them. `Realm` in `worlds.dart` lists them from the roots up, with their rules; `RealmSky` in `myth_skies.dart` moves them. A realm is a `Realm`, its island style in `islandStyleOf`, its scene and pictures, a `RealmSky` and a name in `realmName`.

![The nine realms](screenshots/realms.png)

The layers of a panorama are 1080 columns wide and join up with themselves: `MythSky.ring` says so, `SkyFrame.turn` turns them, and `MythSky.around` places what moves among them. `ui/look_around.dart` is the view that a finger turns.

| File in `lib/game/art/` | What it draws |
| --- | --- |
| `myth_skies.dart` | `MythArt` loads the pictures; `MythSky.of(world)` stacks the layers, which sink away at their own speeds, and moves things among them |
| `myth_islands.dart` | The palette of each island style, its masonry (earth, boulders or brick), turf or slab, props, carvings and hanging things |
| `myth_ground.dart` | The hill a round starts on: turf, earth with pockets of stone, ore, and lit hollows |
| `myth_looks.dart` | `MythLook`: dust, ink, interface colours and the tiles that cover the screen on the way in |

The wind of Asgard is drawn as streaks as long as it is strong, and the dark of the Underworld as a shade with holes of light round the ball, the islands and the portals. To add a world: a `WorldId` with its `WorldRules`, an `IslandStyle` with palette and props, a scene in `tool/scenes`, a `MythSky` with its layers in `assets/worlds/myth/`, a `MythLook`, a `WorldMenuTheme`, a `worldCard` and a mark in `tool/pixel_portal.py`.

### The worlds of tales

![The worlds of tales](screenshots/tales.png)

The Long Road, the Corsair Sea, the Winter behind the Door, the Jungle Game and the City of Aladdin are in the spirit of tales and films the owner named. They share the mood and nothing else: no names, characters, logos, lettering or pictures from them, only scenes of our own. Keep it so: the repository is public. Aladdin and his lamp come from the Thousand and One Nights.

The Long Road is a road of realms like the climb to Asgard: `hills`, `oldwood`, `falls`, `halls`, `goldwood`, `plains`, `whitecity`, `blackland` and `doom`, each with a scene of that name. `tales.py` holds what the scenes share: the class `Tale` with its ground, trees, meadow and materials, and houses, horses, tents and domes. `tale_islands.dart` has the islands, `tale_skies.dart` what moves; a row in it is the row in the picture a scene writes to `SCENES_OUT`, less 100. Decks that heel over are drawn column by column (`_paintHeeled`), the beam of the tower by `_drawBeam`.

### The World of Fitness

![The World of Fitness](screenshots/fitness.png)

Aerobics of the eighties: flat candy colours, bold shapes and stripes in the sky, toy-like gear as large as a house and athletes with faces. Its places are `gym`, `track`, `bounce`, `pool` and `summit`, each with a scene of that name; `fitness.py` holds what they share (the class `Fit`, its colours, athletes, crowds, gear). Each place has three layers, `sky`, `land` and `near`, and no `far`, to keep the memory they take low. `fitness_islands.dart` has the islands, `fitness_skies.dart` what moves, with rows as in the worlds of tales. The arrows that run on a treadmill are drawn by `_paintBelt`.

### The stadium all the way round

`tool/stadium_ring.py` joins the owner's stadium picture into a ring, unmirrored, with its two ends in a double tower; `StadiumSky` turns it and flies small wizards far off over it. The ones who hunt the ball (`_drawHunters`) are four times as big, so that they are never mistaken for those. The islands (`IslandStyle.stadium`) are mown turf with tents, goal rings, cups, broom racks and chests of balls.

![The stadium all the way round](screenshots/stadium_ring_preview.png)
