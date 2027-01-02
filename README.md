<div align="center">
  <img src="assets/branding/lactus-logo.png" width="130" alt="Lactus logo: the letter L and a basketball">
  <h1>Lactus</h1>
  <p><strong>Pull back. Find your arc. Land on the next island.</strong></p>
  <p>A one-finger island-hopping arcade for Android and iOS.</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50.3-12AFEC?style=flat-square" alt="Flutter 3.50.3">
    <img src="https://img.shields.io/badge/Flame-1.38.2-FF8C00?style=flat-square" alt="Flame 1.38.2">
    <img src="https://img.shields.io/badge/Offline-Ready-606060?style=flat-square" alt="Works offline">
    <img src="https://img.shields.io/badge/Language-RU%20%2F%20EN-606060?style=flat-square" alt="Russian and English">
  </p>
  <p>
    <a href="#how-to-play">How to play</a> ·
    <a href="#portals-and-worlds">Worlds</a> ·
    <a href="#game-modes">Modes</a> ·
    <a href="#star-challenges">Challenges</a> ·
    <a href="#your-ball-your-court">Customization</a> ·
    <a href="#run-it">Run it</a>
  </p>
</div>

The ball rests in a lantern-lit cave under a pixel hill. Jump out to the right first: the sky outside is full of floating islands. Pull back, use the dotted arc to judge your jump, and release. The islands stand all the way round you: there are no side walls, and a ball that keeps jumping sideways goes once round the world and comes back to where it was. Land on a higher island to score, straight or off the rock of another one; land in its middle to keep your PERFECT streak going. Every round grows a new sky of islands, each one generated in the style of the Pixel Lands art.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.png" width="230" alt="Lactus main menu over the pixel hill and floating islands"><br><b>01 / Step onto the hill</b></td>
    <td align="center"><img src="docs/screenshots/gameplay.png" width="230" alt="Lactus mid-climb: a score of 2 with the ball on a grassy island and more above"><br><b>02 / Keep the streak</b></td>
    <td align="center"><img src="docs/screenshots/challenges.png" width="230" alt="Kobe Bryant and Stephen Curry challenge cards with portraits"><br><b>03 / Accept the challenge</b></td>
  </tr>
</table>

## How to play

| Step | Action | What happens |
| --- | --- | --- |
| Start | Tap anywhere outside the buttons on the main menu | Classic begins in the cave; a pulsing TAP TO PLAY replaces a Play button |
| Aim | Touch anywhere and pull back | The ball stays put; the dotted arc previews the jump, bounces off islands included |
| Jump | Release your finger | The ball flies the opposite way; drag distance sets the power |
| Score | Come down on a higher island | The camera rises to it and new islands appear above |
| Miss | The ball falls below the screen | A card shows the score and your best; a new drag starts another attempt |

Islands are solid from above only: the ball flies up through them and lands when it comes down. The ball has inertia: after a landing it rolls on a little in the direction it was flying, rolls down slopes of the hill, and rolls off an edge it hangs over. You can jump while it rolls, but the jump is weaker (60% of the speed) and the aiming dots turn amber. Every row has an island on each of the four sides of the world, so there is a way up to the left and to the right. Higher up, islands get narrower and further apart. Landing back on the same island, or on the hill, earns nothing and breaks the streak.

### What a landing is worth

```text
PERFECT    +2  →  +3  →  +4  →  +5 (max)
BOUNCE     +1 added to the landing's score
```

| Landing | Points |
| --- | --- |
| Middle third of a new island | PERFECT: 2 for the first, 3 for the next in a row, then 4 and 5 |
| Anywhere else on a new island | 1; the PERFECT streak resets |
| After bouncing off the rock of an island in flight | A +1 BOUNCE bonus, however many bounces |
| The same island, the hill or the cave | 0; the streak resets |

Jumping over an island scores only the island you land on; the ones you skipped no longer count. A PERFECT landing after a bounce earns both, so the first one scores 3. Your best score and ten best completed rounds are saved on the device.

## Portals and worlds

In a journey every world is a road of 12 islands. The last row is wide and safe, and over each of its four islands hangs a portal to a different world; there are no more islands above, so the only way on is to jump in, and which way round you go says where you end up. The worlds are random: any but the one the ball is in and the one it just came from. The view through the portal and the mark above it say where it leads. Fly in and the screen closes over the ball in the style of that world; when it opens again, the ball stands on the island it jumped from, in the new world. The score carries on. Challenges have no portals: their road never ends.

On rare landings (one in 20) a stray portal suddenly opens right beside the ball, leading somewhere at random. It closes after 7 seconds, so jump in at once or let it go.

Lose in a world and you stay there: the next round starts from the hill in the same world. Going through the main menu starts from Pixel Lands again.

Islands are solid rock, pixel for pixel: a ball that hits one from below or from the side bounces off instead of passing through, and the jump preview bounces the same way. Some islands are cracked: they start to crumble when the ball lands and break into falling pixels about two seconds later, taking the ball with them. The first islands of a road and the last one never crack.

| World | Portal | What changes |
| --- | --- | --- |
| Pixel Lands (home) | The hill and the trees, a house above | The world the game starts in: a meadow with trees all the way round, a camp, a manor, a great tree with a house in its branches, a windmill and a castle on the way, snowy mountains behind them, a balloon above and treasure under the grass. Pixel blocks cover the screen on the way back |
| Ice Peak | Snowy peaks, a snowflake above | Points ×2. The ice is slippery: the ball keeps more of its speed and rolls much further, often off the edge. Stand still for more than two and a half seconds and the ball slowly freezes, for seven seconds more: frost creeps over it and its jump gets weaker, down to about a third. Winter night all the way round: northern lights over a village with its lit fir, a stave church, skaters and a fisherman on the lake, a white bear with her cub, monkeys in a hot spring, a cable car, an observatory, and every 26 seconds Santa's sleigh crosses the sky; frost creeps over the screen on the way in |
| The Moon | The Earth in black space, a crescent above | Points ×2. Gravity is 40% of home, so jumps go a little further and hang in the air much longer. Instead of islands the ball jumps on ten things that came loose from somewhere, or somewhen, drawn at twice the detail of the rest: a time machine built from a sofa, a pocket watch leaking time, a tourist's suitcase with the tourist inside, a toaster that flies, a town at night under a wind-up glass dome, a visitor asleep in a poor disguise, a telephone that looks back, a hat with a crew, a snail with a clockwork shell and a croissant with portholes. None has a level top: the ball hops on the drawn outline, rolls down into the hollows and falls off the edges; the same one never follows itself. They float weightless, swaying slowly up and down and from side to side, and carry the ball with them; the preview shows where they will be. The sky is the real one: 766 catalogue stars in their places, with their true brightness and colour, the Milky Way where it runs, and the constellations round the Earth in Aries (Orion, Taurus with the Pleiades, Perseus, the Great Dog with Sirius) in thin, faint lines. The Earth turns slowly among them while a second Earth from another reality, violet and rust-red, drifts closer; 26 seconds after the ball arrives they touch, a seam of lava opens between them, both stop turning, and pieces of the two crusts float gently away. Below lies the bare grey Moon in low sunlight, craters inside craters, with the flag of Kazakhstan on its pole (planted where nothing hides it as the ball arrives, or on the hill beside the ball when a round starts here) and Baron Crater, the game's own hapless villain, who has become the Moon's first pop star and dances beside his crashed teapot rocket; LOOK AROUND shows the rest of the Moon under the whole real sky: a lander, a rover, a base with a garden under glass, a great dish, visitors with a broken saucer and the stone hare with his mortar; a star iris closes on the portal on the way in |
| Ember Lands | The smoke of the volcano, a flame above | Points ×3. Lava rises from below. It starts just under the screen, creeps up a little faster every second you stay, and never drops far behind as you climb; it waits while the ball rides a portal. If it reaches the ball, the round is over. Islands close above the lava crumble into it. Every 14 seconds the volcano erupts for 4: the sky flashes, a fountain of lava and glowing bombs fly from the crater, rivers of lava run down its flanks, an ash column rises, and the lava below climbs 1.8 times as fast. Dark stone islands with glowing veins, dripping lava and small fires. Five volcanoes stand round the horizon, two of them awake, over a town buried in ash, a lake of melt with a stone bridge, geysers, the bones of a dragon and a living one asleep about her eggs; flames lick up over the screen on the way in |
| Wizard Stadium | The striped pitch, a goal ring above | Points ×3. Three wizards on brooms circle the ball and hunt it: now and then one stops, points its wand and dives at the spot where the ball rests, sooner each time. A line of sparks and a ring of light that closes round the ball give you more than a second to jump off; a ball that stays is caught, and the round is over. They leave it in peace on the grass and under the portals. The stands go all the way round, made from the owner's own picture, with its wizards in flight |
| Olympus | The mountain of the gods, a bolt above | Points ×2. The islands rest on cloud: a ball that comes down hard is thrown up again with half its speed, and may be thrown on out of the hop. Peaks above a sea of cloud, each with one thing on it: the temple of Zeus, the round temple where Hestia's fire burns, a waterfall, Zeus on his throne with Victory in his hand, the hall of the feasts and the gate of clouds; eagles and Pegasus fly between them |
| Asgard | The world tree, a rune wheel above | A climb up the world tree through all nine realms, eight islands in each, every realm with a rule and a panorama of its own; the table below lists them. A lost round goes on from the realm it was lost in. In the city a wind blows one way, dies down and turns, there and back in nine seconds; the streaks in the air show it and the preview counts it in. A golden city with the rainbow bridge at its gate and two watchtowers, the hall roofed with shields, Heimdall's tower with his horn, the world tree with its squirrel, Idunn's apple trees and Thor's hall, each on a rock of its own over the clouds |
| Atlantis | The sunken city, a trident above | Points ×2. Under water the ball sinks slowly, the water slows it down, and one more throw may be made on the way. The rings of wall, the silver temple and the golden Poseidon of Plato's tale, a ship of Athens on the bottom, coral, kelp and a fallen giant's head, with shoals and a whale |
| The Underworld | The palace of the dead, a skull above | Points ×3. It is dark: the ball lights what is near it, and the islands and portals only glow. The palace of Hades with Cerberus at its doors, Charon's boat and the shades that wait for it, Sisyphus, Tantalus and Ixion, the bronze gates of Tartarus, and a breach in the rock with the golden day of Elysium |
| Sands of Ra | The pyramids, an ankh above | Points ×3. The ball is one and a half times as heavy, and an island sinks under it, faster and faster, until it falls apart. Egypt in its great days: the pyramids and a temple gate behind the Nile with its sailing boats, then the desert with the Great Sphinx, the step pyramid of Djoser, the temple cut into the rock at Abu Simbel, the two Colossi of Memnon, a caravan and an oasis |
| Sky of Tengri | The steppe, a sun above | Points ×2. The islands turn slowly round the world, every row the other way: wait for the one you want to come by. The tree of life with the golden egg on top and a serpent round its trunk, Kazakh yurts, herds, camels, a swing, a rock with old drawings and stone men on the steppe, a golden eagle and a winged horse under Khan Tengri |
| Land of Spirits | The lake, a red gate above | Points ×2. Left and right are swapped, as in a mirror: the ball flies to the side it was pulled to. The holy cone over a lake at dusk, a red gate in the water, a pagoda, the steps of a thousand gates with their foxes, a bamboo grove where one stalk shines, cherry trees, lanterns on the water and wandering souls |
| The Long Road | A hill with a round door, a ring above | Points ×2 to ×4. One journey through nine lands, eight islands in each, every land with a rule and a panorama of its own; the table below lists them. A lost round goes on from the land it was lost in |
| Corsair Sea | A black ship under the moon, a skull above | Points ×2. The islands are decks and the swell heels them over, now to one side and now to the other: a ball left alone rolls overboard. While you aim you hold on to it. A ship in rags, a harbour on stilts, a fort and its lighthouse, a rock like a skull, a kraken with a ship in its arms and an island with a chest |
| Winter Behind the Door | A lamp in the snow, a street lamp above | Points ×2. Deep snow holds the ball where it lands, and the frost sets in as on Ice Peak. A wardrobe with fur coats in it, a palace of ice with a court of statues, a sledge, a lodge on a frozen pond; half way round it thaws: a broken table of stone, a lion on his rock, blossom and a castle by the sea |
| Jungle Game | The open board, a die above | Points ×3. Every three islands dice bring another rule: wind, springs, a mirror, night, islands that walk, or ice. A board with a glass in it, dice as large as houses, a mansion the vines have taken, a stampede, a stone face with green eyes, a rope bridge over crocodiles and plants that bite |
| City of Aladdin | The palace of domes, an oil lamp above | Points ×2. The lamp grants every throw a second one in mid-air. A palace and a bazaar at nightfall, the lamp and its blue smoke, a cave whose mouth is a beast of sand, camels, an oasis, and a carpet that flies over the roofs |
| City of the Sun | The Great Temple, a pyramid above | Points ×2. The islands glide from side to side, but while you aim they almost stop. Tenochtitlan on its lake at dawn: the Great Temple of the Mexica with its two shrines, a ball court with a game on, the causeway and floating gardens, a market and the eagle on its cactus; the Sun Stone turns in the sky and a feathered serpent winds across |
| World of Fitness | A giant with a barbell, a dumbbell above | Points ×2 and ×3. Aerobics of the eighties in candy colours: five places, eight islands in each, every place with a rule and a panorama of its own; the table below lists them. A lost round goes on from the place it was lost in |

The nine realms on the way up the world tree:

| Realm | Rule | What is there |
| --- | --- | --- |
| Helheim | Dark but for the ball's light, points ×2 | The hall of Hel, the bridge thatched with gold and its maiden, the hound Garm, a hall woven of serpents |
| Niflheim | Slippery ice, ×2 | The dragon Nidhogg at the root, the boiling spring, the cow Audhumla licking a man out of the ice, a ship frozen in |
| Muspelheim | An island burns away under the ball, ×3 | Surt with his burning sword, riders of fire, the ship Naglfar, falls of fire |
| Svartalfheim | The islands go up and down like lifts, ×3 | The dwarves' golden hall, forges with the hammer and the ring, carts of ore, crystal |
| Jotunheim | Islands far apart, and longer throws, ×2 | The gate of Utgard, Skrymir asleep, Mimir's well with Odin's eye, a mammoth and her calf |
| Midgard | The rows of islands turn, each the other way, ×2 | Long houses, dragon ships, a stave church, and the serpent that bites its tail |
| Vanaheim | The turf throws the ball up again, ×2 | Fields of gold, flowers taller than a man, falls, the harbour of Njord, the golden boar |
| Alfheim | The ball weighs a third, ×2 | Spires of pearl, glowing trees, rings of mushrooms, the white stag, elves dancing |
| Asgard | The wind blows and turns, ×3 | The golden city |

![The nine realms](docs/screenshots/realms.png)

The nine lands of the Long Road:

| Land | Rule | What is there |
| --- | --- | --- |
| Green Hills | Nothing out of the ordinary, points ×2 | Homes with round doors, a mill, a party under lanterns, a cart of fireworks |
| Old Wood | The islands walk from side to side, ×2 | Trees that look back, a house by a pool, a web and its spider |
| Valley of Falls | The ball weighs less than half, ×2 | Halls under waterfalls, bridges, a ring of chairs |
| Halls Below | Dark but for the ball's light, ×3 | Pillars without end, a gate of shining letters, a narrow bridge over fire and the shade at its end |
| Golden Wood | The leaves throw the ball up again, ×2 | A town in the trees, a basin to look into, a boat like a swan |
| Plains of Riders | The wind blows and turns, ×2 | A golden hall on its hill, riders, a wall across a gorge, a beacon |
| White City | The islands go up and down, ×3 | A city in terraces, two kings of stone over a river, a white tree |
| Black Land | The beam of the tower: an island it finds you resting on falls apart. The edge it comes from glows first; be in the air as it passes, ×3 | The tower with its eye, a gate, camps, lights in a marsh |
| Mountain of Fire | An island burns away under the ball, ×4 | The mountain with a door in it, falls of fire, a ring on a stone |

The five places of the World of Fitness:

| Place | Rule | What is there |
| --- | --- | --- |
| Iron Hall | The ball weighs more and flies less far, points ×2 | A giant lifting a barbell, a gallery with tall windows, weights, a bicycle, punch bags |
| Running Track | The islands are treadmills: a ball at rest is carried off; while you aim they almost stop, ×2 | Treadmills, a shoe as large as a house, hurdles, a stopwatch, the finish and its stand |
| Trampoline Park | The islands throw the ball up again, ×2 | A tower of trampolines, pits of foam and of balls, a slide, rings, an inflatable castle |
| Great Pool | Under water: a slower ball and a second throw, ×2 | The bottom of a pool with pictures in its tiles, a duck, swimmers, goggles, a slide |
| Champions' Wall | The islands go up and down, ×3 | Climbing towers, a golden cup, tents and paper mountains |

![The World of Fitness](docs/screenshots/fitness.png)

These worlds are in the spirit of well-known tales and films. All of it is drawn for the game: no names, characters, logos or pictures from them. Aladdin is a tale of the Thousand and One Nights.

![The worlds of tales](docs/screenshots/tales.png)

Every world is drawn in a manner of its own, like a dimension of an animated series: stained glass, a tapestry, clay, water colours, a comic, charcoal, cut paper and more (`docs/WORLD_ART.md`).

Every world goes all the way round. The scenery turns with the ball as it jumps round, and LOOK AROUND in the pause menu lets a finger turn it.

![All the worlds, all the way round](docs/screenshots/panoramas.png)

![Nine throws to the right take the ball once round Olympus and back to the temple it set out from](docs/screenshots/round.gif)

Close the app or leave it mid-round and the climb is kept: the next launch opens the pause menu on the same island with the same score and world, ready to carry on. A round that is over is not kept.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/portal.png" width="230" alt="A ring of fire and flying sparks beside the ball with the Earth and black space seen through it, a crescent above"><br><b>Find the portal</b></td>
    <td align="center"><img src="docs/screenshots/ice.png" width="230" alt="Ice Peak: snowy islands of cracked ice with icicles under northern lights, over a village and a frozen lake"><br><b>Ice Peak</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/moon.png" width="230" alt="The Moon: the ball beside the flag of Kazakhstan on grey cratered ground, a villain in a sequined suit and star-shaped spectacles dancing beside a teapot rocket, a flying sofa, a hat and a town under glass above, and two Earths colliding among the constellations"><br><b>The Moon</b></td>
    <td align="center"><img src="docs/screenshots/fire.png" width="230" alt="Ember Lands: dark stone islands with glowing veins over a smoking volcano and a town buried in ash"><br><b>Ember Lands</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/stadium.png" width="230" alt="Wizard Stadium: a ball on a turf island over the pitch, a ring of red lights closing round it as a wizard in purple aims a wand, towers hung with chequered cloth, gold goal rings and a castle behind"><br><b>Wizard Stadium</b></td>
    <td align="center"><img src="docs/screenshots/match.png" width="390" alt="The match, with the phone on its side: two teams of wizards on brooms round the red ball, with the points of both teams at the top"><br><b>Wizard Match</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/olympus.png" width="230" alt="Temples on peaks above sunlit clouds"><br><b>Olympus</b></td>
    <td align="center"><img src="docs/screenshots/asgard.png" width="230" alt="A golden city above the clouds with a rainbow at its gate"><br><b>Asgard</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/atlantis.png" width="230" alt="A sunken city of temples and ring walls, with fish and a whale"><br><b>Atlantis</b></td>
    <td align="center"><img src="docs/screenshots/underworld.png" width="230" alt="A dark cavern lit round the ball, with the palace of Hades over a dark river"><br><b>The Underworld</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/sands.png" width="230" alt="Pyramids and a temple over the Nile, with sailing boats"><br><b>Sands of Ra</b></td>
    <td align="center"><img src="docs/screenshots/tengri.png" width="230" alt="A tree with a golden egg, yurts and a winged horse"><br><b>Sky of Tengri</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/spirits.png" width="230" alt="A great moon over a snowy cone, a pagoda and a red gate"><br><b>Land of Spirits</b></td>
    <td align="center"><img src="docs/screenshots/sun.png" width="230" alt="A temple with two stairs and two shrines under the Sun Stone"><br><b>City of the Sun</b></td>
  </tr>
</table>

Portals are drawn in code on the same pixel grid (`lib/game/art/spark_portal.dart`): a spark races round and draws a ring of fire, the ring opens onto a view of the world beyond, and sparks fly off along its edge and fall in arcs.

The game starts in **Pixel Lands**: a pixel sky with clouds and a sun over a grassy hill with tall trees and a lantern-lit cave, from the owner's Gemini picture. The sky drifts at half the camera's speed while the hill stays put. The floating islands are generated in code in the same style: thick bumpy grass caps, soil wedges with a lit rim, hanging roots, rocks, vines, tall grass and flowers. Ice Peak and the Ember Lands reuse the shapes and draw them as snow over glacier ice with icicles or as ash over dark stone with glowing cracks; over the Moon float objects instead. The sky the Moon is played under is drawn in code too; the scenery of the other worlds is built in 3D by the scripts in `tool/scenes`; the stadium is the owner's own picture, unchanged.

## Game modes

MODES on the main menu opens the list. Each mode, and each dimension played on its own, keeps its own record. Tapping past the buttons on the main menu starts a Journey.

| Mode | Rules |
| --- | --- |
| Journey | The game as described above: roads of 12 islands, portals to anywhere, and it lasts until the ball falls |
| Sprint | 40 seconds that start with the first throw. A new island gives 1.5 seconds back and a portal 6, never above 40. Roads are 8 islands long |
| Flood | Lava rises in every dimension, on top of its own rules |
| Chaos | Every portal shuffles the rules: the look of one dimension with the rules of another. Roads are 6 islands long |
| Grand Tour | Through every dimension once, on roads of 5 islands, and back home to finish |
| One Dimension | An endless road in the dimension you pick |
| Wizard Match | Seven a side in the Wizard Stadium, with the phone on its side |

### The Wizard Match

Two teams of wizards on brooms, yours marked in orange and the other in blue, play a match, seven a side: three strikers, two stormers, a warden and a tracker. The red ball through any of the other team's three rings is 10 points; the warden guards them, and the team that conceded brings the ball back into play. Two spiked balls fly about and daze whoever they hit, who drops the ball; stormers send them at the others with their hammers. The winged ball shows itself now and then; only a tracker can catch it, for 150 points, and that ends the match. There is no clock, and the team with more points wins, whoever caught the winged ball. You play with single throws: the arrow shows what the next drag throws. With the ball it is the ball, to a team mate or at a ring; without it, a spiked ball from a stormer's hammer; near the winged ball, your tracker. An opponent that means to take the ball winds up first (a "!" and a closing ring): throw it in time, and one that rams you after that gives you a free throw against the warden alone. Every goal also counts for the round like a landing. The game ends with the match, won or lost. The stadium, the wizards and the balls are the owner's own picture: its five wizards and its balls come alive where they are painted.

<p align="center">
  <img src="docs/screenshots/modes.png" width="280" alt="The list of modes: Journey, Wizard Match, Sprint, Flood and Chaos, with records">
  <img src="docs/screenshots/dimensions.png" width="280" alt="The list of dimensions, each with its sign and its rule">
</p>

## Star challenges

Six challenges named after basketball stars. Each player has a goal; Kobe's and Dirk's challenges also have a timer. Pausing or opening a menu does not use up game time.

| Player | Challenge | Goal |
| --- | --- | --- |
| Kobe Bryant | Race for Points | Score 24 points in 90 seconds |
| Stephen Curry | Sharp Shooter | Make 5 PERFECT landings in one round |
| Michael Jordan | Three in a Row | Make 3 PERFECT landings in a row |
| LeBron James | All-Rounder | Make 3 PERFECT landings and 2 wall bounces in one round |
| Shaquille O'Neal | Jump Power | Score 18 points and bounce off a wall 3 times in one round |
| Dirk Nowitzki | Precision Under Pressure | Make 4 PERFECT landings in 60 seconds |

<p align="center">
  <img src="docs/screenshots/challenges-more.png" width="280" alt="Shaquille O'Neal and Dirk Nowitzki challenges with portraits fading into the card backgrounds">
  <img src="docs/screenshots/challenge-play.png" width="280" alt="Dirk's challenge in play: 1 of 4 PERFECT landings and 56 seconds remaining">
</p>

These goals were designed for Lactus. They are not real records or challenges issued by the athletes. The project is not affiliated with the NBA or the players. [Photo sources and attribution](assets/players/LICENSES.txt).

## Your ball, your court

Ten ball designs: Classic, Graffiti, Galaxy, Lava, Ice, Chrome, Snakeskin, Airless, Retro, and Winged, a golden ball with feathered wings that flap in flight. Every ball is 32-bit pixel art on the same grid as the islands: 16 frames of spin, a squash on landing, and light that stays at the top left while the ball turns.

Every ball can do something the others cannot. The strong abilities recharge while you play; a ring of dots round the ball fills up, and two sparks circle it when it is ready. No ability gives points, and none counts in the star challenges or the Wizard Match.

| Ball | Ability | Recharge | Opens by passing |
| --- | --- | --- | --- |
| Classic | A PERFECT streak survives a slip | 20 s | open from the start |
| Graffiti | Paints islands; coming back to its paint keeps the streak | always on | Pixel Lands |
| Galaxy | Three throws in a row in Moon gravity | 30 s | the Moon |
| Lava | Bounces up off lava; burning islands hold twice as long | 30 s | the Ember Lands |
| Ice | Never freezes; cracked islands hold twice as long | always on | Ice Peak |
| Chrome | Hardly moved by wind; bounces harder off rock | always on | Atlantis |
| Snakeskin | Grips the edge of an island | always on | City of the Sun |
| Airless | A throw within a second of landing is 15% stronger | always on | Olympus |
| Retro | A fall is rewound to where the last throw was made | 60 s | Sands of Ra |
| Winged | One more throw in mid-air | 20 s | Wizard Stadium |

A world is passed when the ball leaves it through the portal at the end of its road. To have every ball open from the start, set `ballsOpenByWorlds` to `false` in `lib/data/customization_catalog.dart`.

Choose the painted islands sky, a light background, an indoor court, or its evening variant. Over the other backgrounds the hill and islands stay; only the sky changes. You can also pick a photo from your gallery: it stays on your device.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/balls.png" width="280" alt="Ball catalog: each ball with its ability, its recharge time and, for a locked one, the world that opens it"><br><b>Your shot, your style</b></td>
    <td align="center"><img src="docs/screenshots/settings.png" width="280" alt="Settings on Ice Peak in frost blue: sound, vibration, and Russian or English language selection, with snowflakes and an icy ground strip"><br><b>Your settings</b></td>
  </tr>
</table>

Switch between Russian and English instantly, including from the pause menu, without losing the current jump or score. Sound and vibration have separate controls. A PERFECT landing, a landing on a new island, a plain touchdown and a portal each have their own 8-bit sound and vibration.

### Admin panel

Settings have an admin panel behind a password. It opens every ball, starts a round in any world or realm, and changes the game itself: gravity, throw power, speed, islands, lava, wind, points, recharge, stray portals, sprint time and the length of the road, plus a ball that cannot be lost. A round of a changed game sets no records. Only a salted hash of the password is in the source (`lib/data/admin_gate.dart`); it keeps players out, not someone who builds the app.

<p align="center">
  <img src="docs/screenshots/admin.png" width="280" alt="Admin panel: switches for an immortal ball, abilities and unlocking, and sliders for gravity, throw power, speed and islands">
</p>

## Interface

The menus follow four classic rules of interface design.

| Rule | What it means here |
| --- | --- |
| Hick's law: fewer choices decide faster | Home shows one prompt and three tiles. Pause leads with Resume, then Restart and Menu, then two small links |
| Fitts's law: big, close targets are quicker | The tiles sit low, in thumb reach; Resume is the biggest button; every control is at least 48 dp |
| Jakob's law: people expect what other games do | Tap to play, pause in the corner, a game over card with score and best, a standard back arrow |
| Law of proximity: related things sit together | Best score sits by the trophy, score and best share the pause header, sound and vibration share one card |

Buttons, cards and HUD chips are drawn as pixel art: corners cut in square steps, a hard rim, a lit top edge, a shaded bottom edge and a darker base under each button, with pixel-font labels. The start screen keeps its layout and colours with its slanted tiles stepped into pixels. Once a round is on, pause, settings and the pages opened from them take the look of the world the ball is in: its colours, pixel titles and a strip of its ground. A forest night with wooden buttons at home, frost blue on Ice Peak, space violet with a falling meteorite on the Moon, ash and sparks in the Ember Lands, the deep blue of a summer sky with gold, teal, wooden buttons and a goal ring in the Wizard Stadium. The buttons stay in the same places in every world.

<p align="center">
  <img src="docs/screenshots/pause.png" width="280" alt="Pause on the Moon in space violet: score 13 at the top, pixel PAUSED title, a large violet Resume button, Restart and Menu in meteorite orange, then My ball and High scores links over a strip of moon dust">
  <img src="docs/screenshots/game-over.png" width="280" alt="Game over card with a score of 9 and a best of 14 over the island sky">
</p>

## No connection needed

The game works offline. There is no registration, advertising, in-app purchasing, or analytics. Scores, ball selection, backgrounds, and settings are stored locally. Developers need internet access to download Flutter and dependencies for the first time; players do not need it to run the built app.

## Under the hood

| Layer | Responsibility |
| --- | --- |
| Dart / `game_core` | Physics, states, landings, island layout, portals, worlds, rolling with inertia, rising lava, and scoring without Flutter or Flame dependencies |
| Flame / `game` | Rendering, generated pixel islands and world skies, pixel ball, portal and Earth sprites, transitions, effects, sound, and the game loop integration |
| Flutter / `ui` | Menus, touch input, HUD, pause, settings, and customization |
| `data` | Player profile, ball catalog, languages, and challenge rules |
| `config` | Numeric parameters for physics and visuals |

Physics runs at a fixed step of **1/120 second**. The jump preview uses the same calculations as the actual flight and stops where the ball would land. This is the simulation step, not a promise of 120 FPS on every device. Islands are generated from a seed per round, so a fixed seed replays the same sky in tests.

```text
Lactus/
├── lib/
│   ├── main.dart             App entry point
│   ├── game_core/            Pure Dart game logic
│   ├── game/                 Flame and feedback
│   ├── ui/                   Flutter screens and input
│   ├── data/                 Profile and catalogs
│   └── config/               Game parameters
├── assets/                   Logo, balls, court, world pictures, portraits, and sounds
├── android/                  Android project
├── ios/                      iOS project
├── test/                     Unit and widget tests
├── integration_test/         Island hop and frame timing checks
├── scripts/                  Analysis, test, and core benchmark commands
├── tool/                     Sound synthesizer and pixel sprite generators
└── docs/                     Screenshots and asset provenance
```

## Run it

Requires **Flutter 3.50.1+** and **Dart 3.14+**. Verified configuration: Flutter 3.50.3, Dart 3.14.3, Flame 1.38.2. Dependency versions are pinned in `pubspec.lock`.

```bash
git clone https://github.com/TeemFlash/Lactus.git
cd Lactus
flutter pub get
flutter devices
flutter run -d <device-id>
```

For Android, install the Android SDK and set up an emulator or a phone with USB debugging. For iOS, use macOS and Xcode, then configure signing in `ios/Runner.xcworkspace`.

### Checks

```bash
flutter analyze
flutter test
```

Both checks were run before publication: no analyzer issues and **334 tests passed**. Coverage includes physics and bounces, islands all the way round and a ball that jumps once round the world, landings from above, island generation in every style, solid islands that the ball and the preview bounce off, roads of 12 islands that end at a portal, cracked islands that crumble, frost on Ice Peak, things over the Moon that float, carry the ball, make it hop and let it roll off, eruptions, a round kept when the app closes, a bot that climbs 60 islands on 60 layouts without a miss, portals that a plain jump never enters, rides through every world in order and back home, a start that rests on the grass, rolling with inertia off edges and down slopes, a weaker jump while rolling, longer rolls on ice and the Moon, Moon gravity and reach, the rule of each mythical dimension, of each of the nine realms and of the nine lands of the Long Road, the five places of the World of Fitness and its treadmills, decks that heel over, the beam that finds a resting ball, dice that a saved round remembers, panoramas that join up, the pictures of its scenery, the hill it starts on and a bot that climbs through all of them, every mode with its clock, end and record, lava that waits during a ride, keeps up with the climb and ends the round when it reaches the ball, the pixel skies with lit mountain faces, the aurora's rays, the real stars over the Moon, the volcano and the turning Earth, the stadium's picture and wizards, the wizards who hunt the ball and the warning they give, the screen turning on its side and back, the Wizard Match (the roles, goals through each ring, saves, the winged ball and who may catch it, points deciding the match, spiked balls, a wind-up and a lunge, a foul and its free throw, what a drag throws, a bot that mostly wins and an idle side that always loses, a round saved mid-match, and the points and game over card on screen), what each ball can do, planned and flown alike in every world, the recharge, the admin panel and its numbers, scoring, launch gestures, persistence, challenge rules, language changes without resetting the round, and the pause, restart and game over screens in the look of each world.

### Build for Android

```bash
flutter build apk --release \
  --target-platform android-arm64,android-x64 \
  --dart-define=HOOPFLICK_DEBUG=false
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. The current configuration uses local debug signing; store publication requires your own release signing setup. The technical package name `com.hoopflick.hoop_flick` is retained so updates preserve existing player profiles.

To diagnose touch input:

```bash
flutter run -d <device-id> --dart-define=HOOPFLICK_DEBUG=true
```

The diagnostic overlay is off in normal builds.

## Project status

| Platform | Verified |
| --- | --- |
| Android | The basket version: release APK, interface, and shots on an API 34 emulator, installed on a Galaxy S23. The island version so far runs in widget tests and rendered screenshots only |
| iOS | Project and icons prepared; build and launch have not been verified |

More worlds, moving islands, obstacles, rewarded missions, and an online leaderboard are not implemented yet. The game has not been published on Google Play or the App Store.

## Assets and rights

The logo, balls, and court were created for the project. The pixel balls and the signs above the portals are drawn by `tool/pixel_balls.py` and `tool/pixel_portal.py`, the portals themselves in code; the Winged ball is an original design. The Pixel Lands picture comes from the owner's Gemini art, and the floating islands are generated in code in its style. Ice Peak, the Ember Lands, the far side of the Moon and most worlds of myth are original 3D scenes built by the scripts in `tool/scenes`; Olympus, Asgard and the Sands of Ra come from pictures the owner supplied. The Wizard Stadium and its wizards are a picture the owner supplied, shown as it is. It resembles a well-known book and film world (a pitch name, house emblems, a castle, a winged ball) and a well-known game's interface; the project holds no licence for those, so replace the picture before publishing the game in a store; the Earth is drawn by `tool/pixel_earth.py` from public domain Natural Earth coastlines. Portraits retain their Wikimedia Commons licenses, and the sounds are synthesized for the game. [All sources and terms](LICENSES.md).

A separate license for reusing the project's own code has not been selected. Making this repository public does not change the licenses of third-party assets.
