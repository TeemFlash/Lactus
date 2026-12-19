# World pictures

A world can use a painted picture instead of its code-drawn backdrop. Put the files in `assets/worlds/`; the game picks them up on start. A world without a picture falls back to the code art in `lib/game/art/`.

| World | Start picture | Optional ground layer | Optional endless tile |
| --- | --- | --- | --- |
| Pixel Lands (home) | `home.jpg` (in the game) | `home_ground.webp` (in the game) | `home_tile.jpg` |

Pixel Lands is the only world for now. Rail Rush and Comic Verse were switched off; their code art is in the git history, and a new world will get its own row here.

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

## Ball and portal sprites

The ball and the portal are drawn on the same grid: 27 art pixels per world unit, scaled up without smoothing, so the ball's pixels line up with the islands'. The ball rests exactly on the grass line of the island under it. `tool/pixel_portal.py` draws the portal: 12 loop frames of a three-armed dithered swirl with a bright rim, a running glint, sparks and motes, plus 6 opening frames, in 56×56 cells. When the ball flies in, a 12-column block wipe in the Pixel Lands colours covers the screen while the ball moves three islands up.
