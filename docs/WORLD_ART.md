# World pictures

A portal world can use a painted picture instead of its code-drawn backdrop. Put the files in `assets/worlds/`; the game picks them up on start. A world without a picture falls back to the code art in `lib/game/art/`.

| World | Start picture | Optional endless tile |
| --- | --- | --- |
| Pixel Lands | `pixel.jpg` | `pixel_tile.jpg` |
| Rail Rush | `rails.jpg` | `rails_tile.jpg` |
| Comic Verse | `comic.jpg` | `comic_tile.jpg` |

## What the pictures must look like

- Portrait 9:16, at least 1080×1920, JPEG.
- **Start picture**: the bottom of the image is the ground where the round starts; the top fades into open sky (or, for a tile, matches the tile's bottom edge).
- **Tile** (optional): a seamless vertical strip whose top edge continues its own bottom edge. It repeats above the start picture forever while the player climbs. Without a tile, the sky continues in the average color of the start picture's top row and slowly gets darker.
- Keep the middle of the picture calm: hoops, ball and portals are drawn on top.
- No text, logos, characters or people.

## How it moves

The picture is fitted to the screen width with its bottom on the ground and slides down at half the camera's speed as the player climbs, so the court above it feels closer. In Pixel Lands the hoops and ball are still pixelated; the picture keeps its own detail.
