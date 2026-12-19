# game_core

Pure Dart with no Flutter, Flame, `dart:ui`, or platform services. `game_session.dart` holds the vector and ball types, the islands, the states (idle, aiming, flying, warping, game over), input in world units, fixed-step physics, landings, the camera and island spawning. `portals.dart` decides when a portal opens, `shot_score.dart` holds scoring and the PERFECT streak, and `terrain.dart` traces the walkable line of the starting hill. Numeric settings are in `../config/game_config.dart`.

Flutter passes coordinates already converted to world units: a width of 10 u, an upward Y axis, and the camera offset included. A drag is capped at `maxDrag`; releasing it launches the ball the opposite way, and the drag length sets the speed. New aims are refused while the ball flies or rides a portal.

## Flight and landings

Physics runs at `fixedDt` (1/120 s) with gravity and side walls; a wall bounce is counted for the BOUNCE bonus. Islands are solid from above only: on each step the ball's lowest point is tested against every island top it crossed on the way down, plus the hill, and the highest one wins. A touchdown on a new, higher island scores; landing on the same island, a lower one or the hill scores nothing and resets the streak. Islands the ball flew past are marked visited, so they no longer count. A ball that drops below the camera by `deathMargin` ends the round.

The jump preview runs the same integrator, gravity and walls as the real flight and stops where the ball would land.

## Islands and camera

Each round draws a seed (`roundSeed`) unless `seed` pins one, so a fixed seed replays the same sky. Islands are kept two screens above the camera; higher up they get narrower and further apart. After a scoring landing the camera eases up over `cameraTime` so the new island sits at `cameraAnchor`. Islands more than 6 u below the camera are dropped, except the one the ball stands on.

## Portals

In classic rounds (`portalsEnabled`), `PortalDirector` draws a random score threshold per portal. When it is due after a landing, a portal opens in the air beside the next island, away from the path of a plain hop, and closes at the next landing. Flying into it switches the state to warping: the ball is pulled in, and at `warpSwitch` it is moved onto the island `portalLift` (3) above the surface it flew from. Islands up to it are marked visited, the camera jumps there, and `ShotScore.portal()` adds `portalBonus` (+3) without breaking the streak. `lifts` counts the rides of a round.

## Time

`simulationTime`, `landTime` and `awardTime` use simulation time, so pausing the game stops them. Local best scores live outside the core, in `PlayerProfile` in `../data/player_profile.dart`.
