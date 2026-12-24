# game_core

Pure Dart with no Flutter, Flame, `dart:ui`, or platform services. `game_session.dart` holds the vector and ball types, the islands, the states (idle, aiming, flying, warping, game over), input in world units, fixed-step physics, landings, the camera and island spawning. `worlds.dart` lists the worlds and their rules, `portals.dart` holds the portal, `shot_score.dart` holds scoring and the PERFECT streak, and `terrain.dart` traces the walkable line of the starting hill. Numeric settings are in `../config/game_config.dart`.

Flutter passes coordinates already converted to world units: a width of 10 u, an upward Y axis, and the camera offset included. A drag is capped at `maxDrag`; releasing it launches the ball the opposite way, and the drag length sets the speed. New aims are refused while the ball flies or rides a portal; an aim may start while the ball still rolls.

## Flight and landings

Physics runs at `fixedDt` (1/120 s) with gravity and side walls; a wall bounce is counted for the BOUNCE bonus. Islands are solid from above only: on each step the ball's lowest point is tested against every island top it crossed on the way down, plus the hill, and the highest one wins. A touchdown on a new, higher island scores; landing on the same island, a lower one or the hill scores nothing and resets the streak. Islands the ball flew past are marked visited, so they no longer count. A ball that drops below the camera by `deathMargin` ends the round.

The jump preview runs the same integrator, gravity and walls as the real flight and stops where the ball would land.

## Islands and camera

Each round draws a seed (`roundSeed`) unless `seed` pins one, so a fixed seed replays the same sky. Islands are kept two screens above the camera; higher up they get narrower and further apart. After a scoring landing the camera eases up over `cameraTime` so the new island sits at `cameraAnchor`. Islands more than 6 u below the camera are dropped, except the one the ball stands on.

## Portals and worlds

In classic rounds (`portalsEnabled`) each world is a road of `islandsPerWorld` (12) islands. The last one (`end`) is at least 1.2 u wide, never cracked and never moves; when it is made, a portal opens `endPortalRise` above it, and no island is made above it. It leads to a random world other than the current one and the one the ball came from, the same for a round and its save. `islandsLeft` counts what is left of the road. Challenges have no portals and an endless road; `openPortal(destination:)` also serves tests and debugging. With `strayPortalChance` a landing on a new island opens a `strayPortal` beside the ball (`openStrayPortal`), clear of rock and, where there is room, of the hop to the next island; it is gone at `closesAt`, `strayPortalTime` later, and is not saved.

A `wide` world (the Wizard Stadium) is played on a phone lying on its side: `worldWidth` is `arenaWidth` (160/9 u) there and the camera holds still over the whole arena. It has no road (`nextIsland` and `islandsLeft` are null) but a pitch at `arenaGround`, and a lid on the sky. The ball can be thrown again in mid-air, `arenaAirThrows` times before it lands (`airThrows` are left, `airborne` stays true while it is aimed). The ball is smaller there (`ballRadius`, `arenaBallRadius`). `looseBalls` (`LooseBall`, `arena_balls.dart`) start where the picture has them and dart about on their own random numbers: a red one scores like a landing and the winged one `goldBallWorth` times that, each back after `looseBallBack`; the spiked one knocks the ball away at `spikedKnock` until the portal is open. Landing on the grass scores nothing. The ball arrives on the centre spot, and the portal onwards opens over it at `arenaPortalY`; beyond it the climb starts again from the hill. The app turns the screen and holds the game for up to a second while it turns.

A world that `chases` (the Wizard Stadium too) has `GameConfig.chasers` (5) wizards on brooms (`Chaser`, `chasers.dart`) who hang where the picture has them (`wizardSpots`), come alive `chaseWake` after the ride is over and chase the ball for `chaseTime` (30 s), at `chaseSpeedStart` up to `chaseSpeedEnd`. They take turns: the nearest goes for the ball, the others hunt a loose ball each (`Chaser.quarry`), hold it for `looseBallHeld` (`LooseBall.holder`) and lose it, or wait `chaseRing` round the player's when there is none left. Within `chaseReach` of a resting ball, and at least `chaseGap` after the last lunge, it picks its spot and winds up (`ChaserMode.aiming`, `diveComing`) for `chaseAim` seconds (`chaseAimStart` down to `chaseAimEnd`), lunges at the spot at `chaseDive` for `chaseDiveTime`, and is spent for `chaseRest`. A wizard in pursuit or in its lunge (`Chaser.catches`) catches the ball within `catchRadius`: the round is over, `catcher` and `caughtTime` say who and when, and it flies off with the ball at `chaseCarry` while the others leave. So a ball that waits is caught within seconds, and one that jumps away in time is not. `chaseLeft` counts down; at 0 (`chaseWon`) the wizards leave at `chaseLeave` and `openPortal()` opens the way onwards. `snapshot()` keeps the time left, and `restore()` starts the chase again with it. `chasesEnabled` (on by default) lets tests leave the wizards out.

Islands are solid. `IslandBody` (`island_bodies.dart`) is the column outline of an island's art, `solidTop` to `solidBottom` per art pixel; after each fixed step the swept path of the ball is sampled every 0.06 u against it, and a hit pushes the ball out and reflects it with `bodyRestitution` and `bodyFriction`. `predictLanding` runs the same code, so the preview bounces too. A landing from above is checked first, against the island's top where it was a step ago.

Over the Moon an `IslandBody` is `uneven`: it has no flat top, `Island.top` is its highest point, and the ball lands on the outline itself (`IslandBody.rest`, smoothed over the steps between pixels). It hops there, keeping `crownBounce` of its speed into the outline and `crownFriction` along it, until it comes down softer than `crownSettle` where the slope is below `crownSteep`; only then has it landed. It rolls along the outline with `crownGrip` times the usual friction, comes to rest where that holds it or in a notch, and rolls off the edges. `predictRest(drag)` flies, hops and rolls a throw out to where it ends up. After a ride `_steady` puts the ball on the nearest spot that holds it, as the island it stands on has changed its shape.

A cracked island (`crackedShareMin` to `crackedShareMax`, more as the climb gets harder, never the first two of a road or the end) starts to crumble at a landing and breaks after `crumbleTime`; it then lies in `debris` for `debrisTime` and a ball on it falls. In the Ember Lands any island within `lavaCrumbleReach` of the lava crumbles in `lavaCrumbleTime`. On Ice Peak (`freezes`) `frost` grows from `frostDelay` after the ball comes to rest over `frostTime`, and the launch speed falls by up to `1 - frostWeakest`. On the Moon (`drifts`) islands sway about their base by `driftX` and `driftY` on their own frequencies. A ball resting on a moving island rides with it, and the preview moves the islands ahead in time (`_ahead`). In the Ember Lands the volcano erupts every `eruptionEvery` for `eruptionTime` (`eruption`, 0 to 1) and the lava rises `eruptionBoost` times as fast meanwhile.

`snapshot()` and `restore()` turn a resting classic round into JSON and back; the app keeps it in `PlayerProfile.savedRound` so a round left by closing the app carries on.

Flying into a portal switches the state to warping: the ball is pulled in, and at `warpSwitch`, while the screen is covered, `world` becomes the destination, `worldVisits` counts up and the ball is put back on the island it jumped from. The score and the streak carry on. `reset(world:)` starts a round from the foot of the hill in that world (home by default): the app passes the world the ball was lost in.

| `WorldId` | `scoreMultiplier` | `gravityScale` | `reachScale` | `slides` | `risingLava` | `freezes` | `drifts` | `chases` | `wide` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `home` | 1 | 1 | 1 | no | no | no | no | no | no |
| `ice` | 2 | 1 | 1 | yes | no | yes | no | no | no |
| `moon` | 2 | 0.4 | 1.15 | no | no | no | yes | no | no |
| `fire` | 3 | 1 | 1 | no | yes | no | no | no | no |
| `stadium` | 3 | 1 | 1 | no | no | no | no | yes | yes |

`gravity` and `maxLaunchSpeed` follow the world. The launch speed scales by `speedScale`, √(gravityScale · reachScale), so on the Moon a full drag reaches 1.15 times as far and as high and the flight lasts about 1.7 times as long; islands spawned for home physics stay in reach. Landings score `ShotScore.land(..., multiplier:)`.

## Rolling

A landing ball keeps the part of its velocity along the ground, times `rollKeep` (`iceKeep` on ice, where `slides` is set), in `rollSpeed`, and rolls while idle or aiming. `_rest(x)` is the height of the ball's centre where it would touch the ground: the flat top of an island plus the radius, a quarter circle round its corner once the centre is past the edge, and on the hill `groundRest`, the highest point of the profile under the ball's footprint. The slope of that line pulls the ball down (`rollInertia` · g · sinθ) and `rollFriction` (`iceFriction` on ice, both scaled by gravity, so the Moon rolls further) slows it. So a ball rolls on after a landing, rolls down slopes of the hill, and rolls off an edge it hangs over even from a standstill. It drops into flight when the ground falls away faster than gravity, bounces off a step steeper than `rollWallSlope`, and stops below `rollStopSpeed` once nothing pulls it on. The throw starts wherever the ball has got to, at `rollJumpScale` of the speed while it rolls (`launchSpeed`); the preview uses the same speed. 

In the Ember Lands (`risingLava`) `lavaTop` starts `lavaLag` below `cameraBottom` when the world changes and rises every tick at `lavaSpeed`, which grows by `lavaAccel` per second spent there up to `lavaSpeedMax`. It is never more than `lavaLag` below the camera, so climbing fast does not leave it behind. It waits while the ball is warping, and when it reaches the bottom of the ball (standing, aiming or flying) the round is over. Leaving the world or `reset()` sets it back to null.

## Time

`simulationTime`, `landTime` and `awardTime` use simulation time, so pausing the game stops them. Local best scores live outside the core, in `PlayerProfile` in `../data/player_profile.dart`.

## The hill and its cave

At home the hill is hollow: above `pixelLandsLedge` the ball meets its top (`ground`), below it the floor of the cave and the low ground on the right (`pixelLandsCave`) and the roof (`pixelLandsRoof`). With `caveStart`, as in the app, rounds at home start at `caveStartX` in the cave (`inCave`), and the first island floats over the middle of the hill, where a throw from the low ground reaches it. Without it, as in most tests, they start on top at `startX`. In the other worlds the hill is solid, a profile of its own without the cliff of the cave's mouth (`farGround`), and rounds start on top of it. `_hitHill` bounces the ball off any rock it flies into.
