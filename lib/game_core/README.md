# game_core

Pure Dart with no Flutter, Flame, `dart:ui`, or platform services. `game_session.dart` holds the vector and ball types, the islands, the states (idle, aiming, flying, warping, game over), input in world units, fixed-step physics, landings, the camera and island spawning. `worlds.dart` lists the worlds and their rules, `portals.dart` decides when a portal opens and where it leads, `shot_score.dart` holds scoring and the PERFECT streak, and `terrain.dart` traces the walkable line of the starting hill. Numeric settings are in `../config/game_config.dart`.

Flutter passes coordinates already converted to world units: a width of 10 u, an upward Y axis, and the camera offset included. A drag is capped at `maxDrag`; releasing it launches the ball the opposite way, and the drag length sets the speed. New aims are refused while the ball flies or rides a portal; an aim may start while the ball still rolls.

## Flight and landings

Physics runs at `fixedDt` (1/120 s) with gravity and side walls; a wall bounce is counted for the BOUNCE bonus. Islands are solid from above only: on each step the ball's lowest point is tested against every island top it crossed on the way down, plus the hill, and the highest one wins. A touchdown on a new, higher island scores; landing on the same island, a lower one or the hill scores nothing and resets the streak. Islands the ball flew past are marked visited, so they no longer count. A ball that drops below the camera by `deathMargin` ends the round.

The jump preview runs the same integrator, gravity and walls as the real flight and stops where the ball would land.

## Islands and camera

Each round draws a seed (`roundSeed`) unless `seed` pins one, so a fixed seed replays the same sky. Islands are kept two screens above the camera; higher up they get narrower and further apart. After a scoring landing the camera eases up over `cameraTime` so the new island sits at `cameraAnchor`. Islands more than 6 u below the camera are dropped, except the one the ball stands on.

## Portals and worlds

In classic rounds (`portalsEnabled`), `PortalDirector` draws a random score threshold per portal. When it is due after a landing, a portal opens in the air beside the next island, away from the path of a plain hop, and closes at the next landing. Each portal has a `destination`: from home Ice Peak, the Moon or the Ember Lands, picked at random; away from home the way back (`leadsHome`) with a chance of `homePortalChance` (30%) that grows by `homePortalChanceStep` for every portal opened in that world, up to `homePortalChanceMax`, and otherwise another far world. A portal never leads to the world the ball is in.

Flying into a portal switches the state to warping: the ball is pulled in, and at `warpSwitch`, while the screen is covered, `world` becomes the destination, `worldVisits` counts up and the ball is put back on the island it jumped from. The score and the streak carry on. `reset()` starts every round at home.

| `WorldId` | `scoreMultiplier` | `gravityScale` | `reachScale` | `slides` | `risingLava` |
| --- | --- | --- | --- | --- | --- |
| `home` | 1 | 1 | 1 | no | no |
| `ice` | 2 | 1 | 1 | yes | no |
| `moon` | 2 | 0.4 | 1.15 | no | no |
| `fire` | 3 | 1 | 1 | no | yes |

`gravity` and `maxLaunchSpeed` follow the world. The launch speed scales by `speedScale`, √(gravityScale · reachScale), so on the Moon a full drag reaches 1.15 times as far and as high and the flight lasts about 1.7 times as long; islands spawned for home physics stay in reach. Landings score `ShotScore.land(..., multiplier:)`.

## Rolling

A landing ball keeps the part of its velocity along the ground, times `rollKeep` (`iceKeep` on ice, where `slides` is set), in `rollSpeed`, and rolls while idle or aiming. `_rest(x)` is the height of the ball's centre where it would touch the ground: the flat top of an island plus the radius, a quarter circle round its corner once the centre is past the edge, and on the hill `groundRest`, the highest point of the profile under the ball's footprint. The slope of that line pulls the ball down (`rollInertia` · g · sinθ) and `rollFriction` (`iceFriction` on ice, both scaled by gravity, so the Moon rolls further) slows it. So a ball rolls on after a landing, rolls down slopes of the hill, and rolls off an edge it hangs over even from a standstill. It drops into flight when the ground falls away faster than gravity, bounces off a step steeper than `rollWallSlope`, and stops below `rollStopSpeed` once nothing pulls it on. The throw starts wherever the ball has got to, at `rollJumpScale` of the speed while it rolls (`launchSpeed`); the preview uses the same speed. A portal that is due waits until the ball stops, since the next hop starts from there.

In the Ember Lands (`risingLava`) `lavaTop` starts `lavaLag` below `cameraBottom` when the world changes and rises every tick at `lavaSpeed`, which grows by `lavaAccel` per second spent there up to `lavaSpeedMax`. It is never more than `lavaLag` below the camera, so climbing fast does not leave it behind. It waits while the ball is warping, and when it reaches the bottom of the ball (standing, aiming or flying) the round is over. Leaving the world or `reset()` sets it back to null.

## Time

`simulationTime`, `landTime` and `awardTime` use simulation time, so pausing the game stops them. Local best scores live outside the core, in `PlayerProfile` in `../data/player_profile.dart`.
