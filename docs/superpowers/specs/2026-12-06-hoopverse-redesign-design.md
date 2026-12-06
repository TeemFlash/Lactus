# Lactus: multiverse comic redesign

Date: 2026-12-06
Status: approved by the owner (2026-12-06)
Visual reference (source of truth for the look): https://claude.ai/artifact/JUFzJm6QanADE9WTH2879K,
section "Объединённый стиль: все экраны".

## Intent

Lactus is a one-finger basketball flick arcade (Flutter + Flame). The owner wants a full
relaunch of its look and feel in the spirit of the "comic multiverse" animation style:
printed-comic halftone dots, CMYK misregistration, glitch slices, graffiti and marker
lettering, thick ink outlines, sound-effect words. Gameplay rules and scoring stay the same.
A later, separate project will add "maps" (worlds with their own rules and looks); this
redesign must make that cheap.

## Goals

1. Restyle every screen to match the canvas: main menu, gameplay HUD, pause, challenges,
   my ball, background, high scores, settings, challenge result.
2. New shot, hit and miss animations that feel physical: squash and stretch from real
   velocity, spin from motion, a springy net, rim impacts, hit-stop, comic overlays.
3. 8-bit power meter while aiming.
4. One theme object holding all colors, fonts and effect settings, so a future map can swap it.
5. Full-screen glitch shader (fragment shader) for the miss transition, with a
   non-shader fallback.

## Non-goals

- No change to game rules, scoring or hoop spawning. (Physics is upgraded, see below.)
- No maps/worlds yet (next project).
- No new ball art; the nine existing ball images stay.
- No Marvel/Spider-Man names, logos, characters, costumes or the "Spider-Verse" title.
  Universe labels are invented (e.g. "HOOP-VERSE 07").

## Anti-goals (failure even if it "works")

- Gameplay feels slower or less responsive (frame drops on mid-range Android, input lag).
- Effects make the court unreadable or cause discomfort: there must be a "Calm effects"
  setting that removes flashes and softens glitch.
- Breaking existing saves (best score, ball, background, sound, vibration).

## Decisions made with the owner

- Direction: the combined style (A comic paper base + B glitch/neon accents + C torn
  paper/marker). See canvas artboards Mix, Game, Pause, Challenges, Balls, Background,
  Records, Settings, Storyboard.
- Language: English only. Remove the RU/EN switch and all Russian strings. Saved
  `language` key is ignored on load.
- Fonts (bundled, OFL): Bangers (display), Permanent Marker (handwritten notes),
  Press Start 2P (power meter only), Rubik 600/800 (small labels and body).
- Build approach: everything drawn in code (CustomPainter, widgets) plus one fragment
  shader for glitch/RGB split. No new raster art.
- Animation feel: realistic motion first (squash/stretch, spin, damped springs), comic
  ink on top.

## Palette and tokens

Paper #F4EBD6, ink #111111, red #E8322A, blue #1F4FD8, yellow #FFD83A, magenta #FF3EA5,
cyan #22E6FF, night ink #1B1F4A, ball orange #FF7A1A. Panel = 4 px ink border + hard
6/6 offset ink shadow, slight rotation (−2°…+2°). Halftone dots via a reusable painter.

## Screens (as drawn on canvas)

- Main menu: settings and high-score panel buttons, BEST sticker with tape, universe tag,
  LACTUS logo with misregistration and two glitch slices, torn magenta strip, halftone
  night skyline, hoop with SWISH! burst, ball with ghost trail, "tap anywhere to play"
  marker note with arrow pointing at the buttons, BALL / CHALLENGES / BACKGROUND panels.
  Tapping empty space still starts Classic.
- Gameplay HUD: big outlined score with misregistration, STREAK ×n tag when streak ≥ 2,
  pause panel button, next hoop drawn dashed, aim dots printed red/blue offset, 8-bit
  POWER meter (10 segments, cyan/yellow/red, Press Start 2P) shown while aiming, challenge
  progress line under the score.
- Pause: PAUSED, SCORE sticker, RESUME / MY BALL / SCORES / MAIN MENU, settings button.
- Challenges: cards as comic covers ("ISSUE #<jersey>"), duotone halftone portrait, title,
  goal, ACCEPT; timer/best stickers; COMPLETED! stamp if already beaten. Photo credits link
  kept.
- My ball: hero preview with burst and RGB-offset ball, 3×3 grid, "ON!" sticker on selected.
- Background: Comic paper (new default look of "plain"), Night city (replaces "night"),
  Court (existing photo with halftone tint), Your photo (halftone tint over the photo).
  Existing ids stay (`plain`, `court`, `night`, `photo`).
- High scores: #1 on a big yellow panel, the rest as tilted strips. Only scores are stored
  today, so no dates.
- Settings: Sound, Vibration, Calm effects (new, persisted), photo credits, version tag.
- Challenge result: comic page with COMPLETED! or TRY AGAIN, same panels.

## Physics upgrade (owner request: build on the current physics, more detail)

The current core is a fixed-step (1/120 s) point simulation: gravity 28 u/s², wall
restitution 0.85, rim restitution 0.55 with a flat 0.98 tangential damping, swept
circle-vs-rim-point contacts, a solid rim underside, a spring settle in the net. Spin is
purely visual (`_ballRotation += v.x * 1.2 * dt` in the renderer). Upgrade, in
`lib/game_core/`, keeping it deterministic and pure Dart:

1. Ball has angle and angular velocity (spin) as real state; the renderer reads them.
2. Release adds backspin like a real shot: 8 rad/s, direction against horizontal travel.
3. Contacts (rim points, rim underside, side walls) use a friction impulse for a thin-shell
   ball (I = 2/3 m r²): sliding is reduced up to Coulomb limit μ·Jn (rim μ 0.35, wall
   μ 0.25), which transfers spin into bounce direction and bounce into spin. This replaces
   the flat 0.98 damping.
4. Light quadratic air drag (0.0015 per unit speed) and spin decay in air (0.3 /s). The aim
   preview uses the same step, so the dotted arc stays exact.
5. In the net, spin decays fast (8 /s) while the ball settles.
6. The core records the latest contact (time, normal, impact speed, kind: rim, underside,
   wall) for the renderer's squash, sound words and shake.

Scoring, sensors, catch rules and spawn are unchanged. Existing physics tests that pin the
old damping are updated to the new model, with the reason in the test.

## Animations (render layer)

The renderer derives visuals from the core state.

- Aim: net stretches with the pull (already spring-based); ball squashes up to 15 % along
  the pull axis; power meter fills by `strength`.
- Launch: net recoils with damped spring overshoot (existing net impulse); ball stretches
  along velocity, factor from speed / vMax (max ≈ 1.25, volume-preserving); 2–3 ghost
  copies (magenta/cyan) spaced by velocity; WHOOSH! word on strong shots.
- Flight: spin from tangential velocity (existing `_ballRotation`), stretch fades near the
  apex; ghost trail.
- Rim contact: 2-frame squash along the contact normal, CLANK!/BANK! word, small screen
  shake (4 px, skipped in Calm).
- Catch: 60 ms hit-stop (render freeze; simulation clock paused), halftone burst behind the
  hoop, SWISH! word with elastic pop (0 → 1.2 → 1), PERFECT ×n +p sticker, score glitch.
- Miss: ball desaturates while falling, glitch shader tear + RGB split (≈200 ms), then
  round-over page "BONK!" with score.
- Comic overlays may step at 12 fps; physics and ball stay at full frame rate.
- Calm effects: no hit-stop flash, no screen shake, glitch replaced by a simple fade.

## Constraints

- Flutter ≥ 3.50.1, Flame 1.38. Portrait only. Offline.
- Existing tests in `test/` must keep passing or be updated where they assert old strings,
  Russian text or the language switch. Keys used by tests (`open-balls`, `game-score`,
  `shot-feedback`, `pause-game`, …) stay.
- Hit-stop must not change simulation results (tests in `hoop_core_test.dart` use the core
  directly; the freeze lives in `HoopFlickGame.update`).

## Left to the builder

File layout of the theme and widgets, painter implementation details, exact easing curves
and timings within the ranges above, how the shader is loaded and its fallback, test
strategy for the visual layer (widget/golden tests where cheap).

## Builder's calls (from the builder check; the owner can overrule)

1. Round over is not a blocking page. After a miss, the court stays up and a "BONK!"
   comic panel with the score drops in over the bottom half; the next drag restarts, as
   today. In a challenge, the existing challenge result page replaces it.
2. COMPLETED! stamp and best stickers use the data that exists today (runtime only). No new
   save fields in this project.
3. Calm effects: hit-stop stays (it is timing, not flashing). Calm removes the ink flash,
   screen shake and glitch shader (replaced by a fade). Default off; on automatically when
   the OS asks for reduced motion (`MediaQuery.disableAnimations`).
4. Performance target: steady 60 fps on the owner's phone. The shader is on by default and
   falls back to the widget-based tear if it fails to load. Halftone patterns are cached as
   images, not drawn per frame.
5. STREAK ×n is the existing perfect streak, shown when it is 2 or more.
6. BANK! fires for any bounce award (rim touch or wall bounce); SWISH! for a clean basket;
   CLANK! on a rim hit during a shot that then misses.
