# Original Ball Designs

Eight images were created for HoopFlick using the built-in imagegen tool in generation mode, not edit mode. The RGBA masters were copied without changes. Each has its own material and design, rather than a color filter; no Pinterest or NBA images were downloaded or included. The classic basketball remains the ninth option, and Winged, drawn entirely in code, is the tenth.

Visual references for types of collectible basketballs: [Wilson collabs](https://www.wilson.com/en-us/basketball/basketballs/collabs-limited-edition), [Maker Series Tempera](https://www.wilson.com/en-us/products/maker-series-basketball-tempera-wz20262), [Airless prototype](https://www.wilson.com/en-us/explore/basketball/airless-prototype). Original images from these sources were not supplied to the generator; the results contain no logos. No CC0 claim is made.

The masters below are no longer bundled in the app. They are the sources of the pixel balls the game draws.

## Pixel versions

The game draws every ball as 32-bit pixel art on the island grid. `tool/pixel_balls.py` reads each master (and `assets/images/basketball.png` for Classic), divides out its baked light, finds its seams and redraws it on a 22-pixel disc. Shading uses four bands with cool shadows and warm lights, a rim light and a white highlight. Each ball gets one palette of 14 to 18 colours and a one-pixel outline. Chrome and the golden Winged ball mirror a small sky-and-ground scene, so they read as metal.

Each sheet holds 16 spin frames in three squash rows: 22×22, 24×19 and 26×16 pixels for the hardest landing. The light stays at the top left while only the surface turns. All ten sheets, with their menu icons and the wings, take about 200 KB. In the Wizard Stadium any ball turns into the red leather one of `arena.png` as it goes through the portal, and back into the chosen one on the way out; it is 28 pixels across in 34×28 cells, on the grid of the stadium's picture, and the script draws it from scratch after the red balls in the stadium's picture. Rebuild them with `python3 tool/pixel_balls.py [skin ...]`.

## Winged

The tenth ball has no master: the script draws a polished gold ball with dark seams and two feathered wings, in four flap frames in `golden_wings.png`. The wings beat 14 times a second in flight and slowly at rest. It is an original design and does not copy any film, book or game prop.

## graffiti

Asset: assets/images/balls/graffiti.png

Prompt:
```
Use case: product-mockup. Asset: one graffiti basketball sprite for mobile game HoopFlick. Create hand-painted street art basketball, bold hot-pink cyan yellow paint splashes, black marker doodles and cartoon arrows, distinct large graphic shapes, pebbled leather texture, black basketball channels, rebellious graffiti style. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## galaxy

Asset: assets/images/balls/galaxy.png

Prompt:
```
Use case: product-mockup. Asset: one galaxy basketball sprite for mobile game HoopFlick. Create cosmic basketball made of glossy midnight-purple resin with luminous blue and magenta nebula swirls and small stars INSIDE the panels, inset black basketball channels, spectacular deep space material. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## lava

Asset: assets/images/balls/lava.png

Prompt:
```
Use case: product-mockup. Asset: one lava basketball sprite for mobile game HoopFlick. Create volcanic basketball, rough dark obsidian stone panels separated by glowing molten orange fissures that follow the basketball channels, bright yellow-orange veins across rocky surface, cinematic lava material, exact spherical silhouette. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## ice

Asset: assets/images/balls/ice.png

Prompt:
```
Use case: product-mockup. Asset: one ice basketball sprite for mobile game HoopFlick. Create ice crystal basketball, translucent frosted cyan-blue ice with crystalline cracks inside, silver-blue recessed basketball channels, cold sparkling highlights, recognizable frozen sphere with basketball panel layout. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## chrome

Asset: assets/images/balls/chrome.png

Prompt:
```
Use case: product-mockup. Asset: one chrome basketball sprite for mobile game HoopFlick. Create polished chrome basketball, realistic reflective silver metal panels with dark charcoal recessed basketball channels, subtle brushed streaks and soft bright reflections, clean futuristic material. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## snake

Asset: assets/images/balls/snake.png

Prompt:
```
Use case: product-mockup. Asset: one snake basketball sprite for mobile game HoopFlick. Create black snakeskin basketball, realistic embossed reptile scales on each curved panel and thin metallic gold recessed basketball channels, luxurious tactile black-and-gold design. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## airless

Asset: assets/images/balls/airless.png

Prompt:
```
Use case: product-mockup. Asset: one airless basketball sprite for mobile game HoopFlick. Create innovative basketball-shaped sphere made of dense coral-orange open honeycomb lattice, physically coherent hundreds of small hexagonal holes revealing darker interior ribs, thick charcoal basketball channel ribs on surface, unmistakably perforated airless ball. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```

## retro

Asset: assets/images/balls/retro.png

Prompt:
```
Use case: product-mockup. Asset: one retro basketball sprite for mobile game HoopFlick. Create retro basketball made of warm ivory, deep navy blue and brick red alternating leather panels, authentic grain and stitched recessed dark basketball channels, classic 1970s collectible look, strong broad color blocks. Fully centered SINGLE complete sphere, frontal orthographic product view, diameter 92% of square canvas, equal margin around edges, studio highlight upper left, detailed real material and dimensional shading, readable when tiny. GENUINELY TRANSPARENT RGBA background outside the sphere. No cast shadow, no floor, no hand, no text, no numbers, no brand, no watermark, no hoop. One ball only. Square 1024x1024. The outside alpha must be zero, never a baked checkerboard.
```
