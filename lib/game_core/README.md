# game_core

Pure Dart with no Flutter, Flame, `dart:ui`, or platform services. `game_session.dart` holds the vector and ball types, the islands, the states (idle, aiming, flying, warping, game over), input in world units, fixed-step physics, landings, the camera and island spawning. `worlds.dart` lists the worlds and their rules, `portals.dart` holds the portal, `shot_score.dart` holds scoring and the PERFECT streak, and `terrain.dart` traces the walkable line of the starting hill. Numeric settings are in `../config/game_config.dart`.

Flutter passes coordinates already converted to world units: a width of 10 u, an upward Y axis, and the camera offset included. A drag is capped at `maxDrag`; releasing it launches the ball the opposite way, and the drag length sets the speed. New aims are refused while the ball flies or rides a portal; an aim may start while the ball still rolls.

## Flight and landings

Physics runs at `fixedDt` (1/120 s) with gravity and no side walls; a bounce off the rock of an island is counted for the BOUNCE bonus. Islands are solid from above only: on each step the ball's lowest point is tested against every island top it crossed on the way down, plus the hill, and the highest one wins. A touchdown on a new, higher island scores; landing on the same island, a lower one or the hill scores nothing and resets the streak. Islands the ball flew past are marked visited, so they no longer count. A ball that drops below the camera by `deathMargin` ends the round.

The world is a ring `ringWidth` (40 u, four screens) round. `x` is never wrapped: a ball that goes round keeps counting on, and `_gather` moves every island and portal by whole turns to the side nearest the ball, so nothing else has to know about the seam. The road is made of rows: `_nextRow` puts one island on each of the `ringSides` sides, a little out of line and up to `ringRise` apart in height, and never one over the rock of the row below. `Island.road` is the row, and `nextIsland` the nearest island of the next one. Above the last row hang four portals to four worlds.

The jump preview runs the same integrator, gravity and islands as the real flight and stops where the ball would land.

## Islands and camera

Each round draws a seed (`roundSeed`) unless `seed` pins one, so a fixed seed replays the same sky. Islands are kept two screens above the camera; higher up they get narrower and further apart. After a scoring landing the camera eases up over `cameraTime` so the new island sits at `cameraAnchor`. Islands more than 6 u below the camera are dropped, except the one the ball stands on.

## Portals and worlds

In classic rounds (`portalsEnabled`) each world is a road of `islandsPerWorld` (12) islands. The last one (`end`) is at least 1.2 u wide, never cracked and never moves; when it is made, a portal opens `endPortalRise` above it, and no island is made above it. It leads to a random world other than the current one and the one the ball came from, the same for a round and its save. `islandsLeft` counts what is left of the road. Challenges have no portals and an endless road; `openPortal(destination:)` also serves tests and debugging. With `strayPortalChance` a landing on a new island opens a `strayPortal` beside the ball (`openStrayPortal`), clear of rock and, where there is room, of the hop to the next island; it is gone at `closesAt`, `strayPortalTime` later, and is not saved.

In the Wizard Stadium (`hunted`) a `Hunt` (`hunters.dart`) sends `hunters` wizards after the ball. They circle it; every few seconds one of them goes from `circling` to `aiming` at the spot where the ball rests, which rides with its island, and after `Hunt.aim` seconds to `diving` at it. Only a diving one catches the ball, and only within `huntEscape` of that spot, so a ball that has jumped off in time is safe. The ground and the last islands of a road are left in peace. `hunt.catcher` is who has caught it. A hunt is not saved: it starts anew with a restored round.

`GameMode.match` is the only `wide` round, played on a phone lying on its side: `worldWidth` is `arenaWidth` (160/9 u), the camera holds still over the whole arena, there are no islands (`nextIsland` and `islandsLeft` are null), and the ball is smaller (`arenaBallRadius`). The app turns the screen and holds the game for up to a second while it turns.

It holds a match, `SkyMatch` (`match.dart`), seven a side: `Role.striker` ×3, `stormer` ×2, `warden` and `tracker` for `Team.home` (the player's, guarding the rings on the left) and `Team.away`. It has its own clock and random numbers and knows nothing of the round. `tick()` runs it through its phases: `waking`, `play`, `goal` (the ball goes to the warden of the team that conceded), `penalty` (a free throw after a foul) and `over`. A goal is `goalPoints`, the winged ball `wingedPoints`; only a dashing tracker catches it, and that alone ends the match. `won` compares the points; a draw counts as won. `control` says what the next drag throws (`Control.ball`, `spiked` or `tracker`), by whom and from where; `grip()`, `fling()` and `letGo()` carry a drag out, and `preview()` gives its dots. The winged ball hides and shows itself (`wingedShows`) and tires over time, so matches last one to two minutes. In a match the session stays `idle` or `aiming`: `beginAim` and `releaseAim` go to the match, `ball` follows its ball, each goal is one landing of `lastAward`, and the winged ball counts as fifteen. The round is over with it; `finished` says that it was won. `snapshot()` keeps the points and the time played, and `restore()` starts the match again with them. `test/match_bot.dart` plays it.

Islands are solid. `IslandBody` (`island_bodies.dart`) is the column outline of an island's art, `solidTop` to `solidBottom` per art pixel; after each fixed step the swept path of the ball is sampled every 0.06 u against it, and a hit pushes the ball out and reflects it with `bodyRestitution` and `bodyFriction`. `predictLanding` runs the same code, so the preview bounces too. A landing from above is checked first, against the island's top where it was a step ago.

Over the Moon an `IslandBody` is `uneven`: it has no flat top, `Island.top` is its highest point, and the ball lands on the outline itself (`IslandBody.rest`, smoothed over the steps between pixels). It hops there, keeping `crownBounce` of its speed into the outline and `crownFriction` along it, until it comes down softer than `crownSettle` where the slope is below `crownSteep`; only then has it landed. It rolls along the outline with `crownGrip` times the usual friction, comes to rest where that holds it or in a notch, and rolls off the edges. `predictRest(drag)` flies, hops and rolls a throw out to where it ends up. After a ride `_steady` puts the ball on the nearest spot that holds it, as the island it stands on has changed its shape.

A cracked island (`crackedShareMin` to `crackedShareMax`, more as the climb gets harder, never the first two of a road or the end) starts to crumble at a landing and breaks after `crumbleTime`; it then lies in `debris` for `debrisTime` and a ball on it falls. In the Ember Lands any island within `lavaCrumbleReach` of the lava crumbles in `lavaCrumbleTime`. On Ice Peak (`freezes`) `frost` grows from `frostDelay` after the ball comes to rest over `frostTime`, and the launch speed falls by up to `1 - frostWeakest`. On the Moon (`drifts`) islands sway about their base by `driftX` and `driftY` on their own frequencies. A ball resting on a moving island rides with it, and the preview moves the islands ahead in time (`_ahead`). In the Ember Lands the volcano erupts every `eruptionEvery` for `eruptionTime` (`eruption`, 0 to 1) and the lava rises `eruptionBoost` times as fast meanwhile.

`snapshot()` and `restore()` turn a resting classic round into JSON and back; the app keeps it in `PlayerProfile.savedRound` so a round left by closing the app carries on.

Flying into a portal switches the state to warping: the ball is pulled in, and at `warpSwitch`, while the screen is covered, `world` becomes the destination, `worldVisits` counts up and the ball is put back on the island it jumped from. The score and the streak carry on. `reset(world:)` starts a round from the foot of the hill in that world (home by default): the app passes the world the ball was lost in.

| `WorldId` | `scoreMultiplier` | `gravityScale` | `reachScale` | `slides` | `risingLava` | `freezes` | `drifts` | `hunted` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `home` | 1 | 1 | 1 | no | no | no | no | no |
| `ice` | 2 | 1 | 1 | yes | no | yes | no | no |
| `moon` | 2 | 0.4 | 1.15 | no | no | no | yes | no |
| `fire` | 3 | 1 | 1 | no | yes | no | no | no |
| `stadium` | 3 | 1 | 1 | no | no | no | no | yes |

The worlds of myth, `isMyth`, each have one rule of their own in `WorldRules`:

| `WorldId` | `scoreMultiplier` | Rule |
| --- | --- | --- |
| `olympus` | 2 | `springs`: a landing faster than `springFrom` hops with `springBack` of its speed; the ball may be thrown out of the hop |
| `asgard` | 2 | the climb through the realms, see below; in the city `windy`: `wind` pushes at up to `windPush`, to and fro every `windTurn` s |
| `atlantis` | 2 | `swims`, gravity 0.5, reach 1.05, gaps 0.9: `waterDrag`, and one more throw in mid-flight |
| `underworld` | 3 | `dark`: only drawing differs |
| `sands` | 3 | `sinks`, gravity 1.5, reach 0.85: an island goes down under a resting ball and breaks at `sinkDepth` |
| `tengri` | 2 | `turns`: the rows of islands go round, each the other way, at `turnSpeed` |
| `spirits` | 2 | `mirrors`: `throwOf(drag)` swaps left and right |
| `sun` | 2 | `sweeps`: islands glide `sweepX` to each side, at `sweepAiming` of their pace while aiming |
| `road` | 3 | the road through its realms, see below |
| `corsairs` | 2 | `heels`: `heelOf(island)` is the slope of a deck, up to `heelMost`, once to and fro in `heelTime`; a ball rolls with `deckGrip` of the friction, but not while aiming |
| `winter` | 2 | `sticks`: a ball stays where it lands; `freezes` |
| `jungle` | 3 | `dice`: every `diceIslands` islands `diceRule` changes, and `rules` with it; the round's seed decides the order |
| `lamp` | 2 | `wishes`: one more throw in mid-air |
| `fitness` | 2 | the road through its realms, see below; `belts` |

Along the Long Road the rules of the realms are known ones but for `blackland`, which is `watched`: every `watchEvery` s `beam` crosses the screen, after a `beamWarning`; an island it finds the ball resting on breaks in `watchCrumble` s.

The World of Fitness is a road of five realms: `gym` has gravity 1.4 and reach 0.9, `track` has `belts`, `bounce` `springs`, `pool` `swims` and `summit` `lifts`. With `belts`, `beltOf(island)` carries a ball at rest along at `beltSpeed`, the other way on every other island, and at `sweepAiming` of that while aiming; at the edge it rolls off.

In Asgard the road goes up the world tree through every `Realm` of `Realm.of(WorldId.asgard)`, `realmLength` islands in each (`islandsPerRealm`, or `islandsPerRealmShort` in a sprint and a tour), and ends at a portal in the last. `Island.realm` tells where an island floats, and so how it looks; landing on the first island of the next realm sets `realm`, `realmSince` and the rules: `helheim` is `dark`, `niflheim` `slides`, `muspelheim` `burns` (an island crumbles `burnTime` after the ball lands on it), `svartalfheim` `lifts` (islands go up and down by `liftY` in `liftTime`), `jotunheim` has reach 1.35, `midgard` `turns`, `vanaheim` `springs`, `alfheim` has gravity 0.35 and `asgard` is `windy`. `reset(world:, realm:)` starts further up; the app passes `retryRealm`. In chaos there is no tree: `realm` is null.

`GameSession.rules` are the rules in force: the world's own, unless the mode changes them. `GameMode` (`game_mode.dart`) is set in `mode` and takes effect with the next `reset()`: `journey`; `sprint` with `timeLeft`; `flood`, `rules.withLava()` everywhere; `chaos`, where each portal takes the rules of another world, `rulesOf`; `tour`, which counts `toured` and ends `finished`; `single`, in `singleWorld` with no portals; `match`, see above. A snapshot keeps them.

`gravity` and `maxLaunchSpeed` follow the rules. The launch speed scales by `speedScale`, √(gravityScale · reachScale), so on the Moon a full drag reaches 1.15 times as far and as high and the flight lasts about 1.7 times as long; islands spawned for home physics stay in reach. Landings score `ShotScore.land(..., multiplier:)`.

## Rolling

A landing ball keeps the part of its velocity along the ground, times `rollKeep` (`iceKeep` on ice, where `slides` is set), in `rollSpeed`, and rolls while idle or aiming. `_rest(x)` is the height of the ball's centre where it would touch the ground: the flat top of an island plus the radius, a quarter circle round its corner once the centre is past the edge, and on the hill `groundRest`, the highest point of the profile under the ball's footprint. The slope of that line pulls the ball down (`rollInertia` · g · sinθ) and `rollFriction` (`iceFriction` on ice, both scaled by gravity, so the Moon rolls further) slows it. So a ball rolls on after a landing, rolls down slopes of the hill, and rolls off an edge it hangs over even from a standstill. It drops into flight when the ground falls away faster than gravity, bounces off a step steeper than `rollWallSlope`, and stops below `rollStopSpeed` once nothing pulls it on. The throw starts wherever the ball has got to, at `rollJumpScale` of the speed while it rolls (`launchSpeed`); the preview uses the same speed. 

In the Ember Lands (`risingLava`) `lavaTop` starts `lavaLag` below `cameraBottom` when the world changes and rises every tick at `lavaSpeed`, which grows by `lavaAccel` per second spent there up to `lavaSpeedMax`. It is never more than `lavaLag` below the camera, so climbing fast does not leave it behind. It waits while the ball is warping, and when it reaches the bottom of the ball (standing, aiming or flying) the round is over. Leaving the world or `reset()` sets it back to null.

## Time

`simulationTime`, `landTime` and `awardTime` use simulation time, so pausing the game stops them. Local best scores live outside the core, in `PlayerProfile` in `../data/player_profile.dart`.

## The hill and its cave

At home the hill is hollow: above `pixelLandsLedge` the ball meets its top (`ground`), below it the floor of the cave and the low ground on the right (`pixelLandsCave`) and the roof (`pixelLandsRoof`). With `caveStart`, as in the app, rounds at home start at `caveStartX` in the cave (`inCave`), and the first island floats over the middle of the hill, where a throw from the low ground reaches it. Without it, as in most tests, they start on top at `startX`. In the other worlds the hill is solid, a profile of its own without the cliff of the cave's mouth (`farGround`), and rounds start on top of it. `_hitHill` bounces the ball off any rock it flies into.

## Powers and tuning

`power` is what the ball can do (`BallPower`; null in challenges, ignored in the match). Those with a `cooldown` recharge in simulated seconds: `powerCharge` runs from 0 to 1, `powerReady` says whether it can be used, `powerUses`, `powerTime` and `powerAt` tell of the last use. Whatever changes a throw also changes `previewTrajectory`, `predictLanding` and `predictRest`; the number of light throws and the stronger throw are fixed when the aim begins.

`tuning` (`GameTuning`) multiplies the game's numbers from the admin panel; `tuned` marks a round that was ever changed, which sets no record. `worldsPassed` and `lastPassed` count worlds left through the portal at the end of the road.
