# Lactus comic multiverse redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Restyle every Lactus screen into the comic multiverse look, upgrade the ball physics (spin, friction, drag), add physical/comic shot animations, and ship a release APK.

**Architecture:** One theme file holds tokens; a small comic widget kit (panel, halftone, misprint text, burst, torn paper) builds every menu. Physics changes live in pure-Dart `lib/game_core/`; the Flame renderer reads ball angle/spin/contacts from the core to draw squash, stretch, ghosts and hoops; Flutter overlays draw HUD, sound words, BONK panel and the glitch shader.

**Tech Stack:** Flutter 3.50.2 (`/opt/flutter/bin`), Dart 3.14, Flame 1.38, flutter_test, a GLSL fragment shader via `FragmentProgram`.

**Spec:** `docs/superpowers/specs/2026-12-06-hoopverse-redesign-design.md` (read it; the canvas it cites is not reachable from here, so the spec's screen text is the reference).

## Global Constraints

- Run Flutter as `export PATH=/opt/flutter/bin:$PATH`. Tests: `flutter test`; lint: `flutter analyze` must report no issues.
- English only. No Russian strings, no language switch, no `AppLanguage`.
- No Marvel/Spider-Man names, logos or terms; universe label is "HOOP-VERSE 07".
- Palette (exact): paper `0xFFF4EBD6`, ink `0xFF111111`, red `0xFFE8322A`, blue `0xFF1F4FD8`, yellow `0xFFFFD83A`, magenta `0xFFFF3EA5`, cyan `0xFF22E6FF`, night `0xFF1B1F4A`, ball orange `0xFFFF7A1A`.
- Fonts (already in `assets/fonts/`): family `Bangers` (Bangers-Regular.ttf), `PermanentMarker` (PermanentMarker-Regular.ttf), `PressStart2P` (PressStart2P-Regular.ttf), `Rubik` (Rubik-Variable.ttf, weights 600/800).
- Panel look: 4 px ink border, hard ink shadow offset (6, 6), rotation within ±2°.
- Keep these widget keys working: `home-empty-space`, `menu-<page>`, `open-balls`, `open-challenges`, `open-backgrounds`, `open-settings`, `open-records`, `game-input`, `game-score`, `game-hint`, `pause-game`, `pause-score`, `shot-feedback`, `challenge-progress`, `challenge-result`, `challenge-result-score`, `challenge-<id>`, `record-<index>`, `photo-credits`, `custom-photo-background`, `input-debug-overlay`. Remove only `language-*` keys.
- Existing saves must load: `bestScore`, `highScores`, ball, background, photo, sound, vibration. A saved `language` field is ignored.
- Game rules, scoring, sensors, catch rules and hoop spawn do not change.
- Commit after each task with a message ending in the two trailer lines:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and
  `Claude-Session: https://claude.ai/code/session_01RgG4zWNJ4CQ7NavfCEN6uk`. Do not push.

## Review Focus

1. Small phones and large text: every menu page must scroll without overflow at 360×640 with text scale 2.0 (the existing test `every page scrolls without overflow at 360x640 and double text` must stay green and cover new pages).
2. Reduced motion / Calm effects: with Calm on or `MediaQuery.disableAnimations` true, no shake, no ink flash, no shader glitch, and hit-stop still does not change the simulation.
3. Old save file with `"language":"ru"`: loads without error, all other fields kept.
4. Shader fails to load (tests, old GPU): the miss transition uses the widget fallback, never throws.
5. Physics sanity at extremes: a ball dropped onto a rim point with zero spin and a ball with huge spin (±200 rad/s) both stay finite, and total speed after any contact never exceeds speed before.

---

### Task 1: Theme, fonts, English only, Calm setting

**Files:**
- Create: `lib/ui/theme/comic_theme.dart`
- Modify: `pubspec.yaml` (fonts block), `lib/main.dart`, `lib/data/player_profile.dart`, `lib/data/challenges.dart`, `lib/data/customization_catalog.dart`, `lib/ui/game_menu.dart`, `lib/ui/game_screen.dart`, `LICENSES.md` (list the 4 fonts and licenses)
- Delete: `lib/data/app_language.dart`
- Test: `test/profile_test.dart`, `test/game_menu_test.dart`, `test/challenges_test.dart`, `test/widget_test.dart` (update), new `test/comic_theme_test.dart`

**Interfaces:**
- Produces:
  - `abstract final class ComicColors { static const paper, ink, red, blue, yellow, magenta, cyan, night, ballOrange; }` (Color constants, values from Global Constraints)
  - `abstract final class ComicFonts { static const display = 'Bangers'; marker = 'PermanentMarker'; pixel = 'PressStart2P'; body = 'Rubik'; }`
  - `abstract final class ComicText { static TextStyle display(double size, {Color color}); marker(double size, {Color color}); pixel(double size, {Color color}); label(double size, {Color color, FontWeight weight = FontWeight.w800}); }`
  - `abstract final class ComicMetrics { static const border = 4.0; static const shadow = Offset(6, 6); }`
  - `PlayerProfile.calmEffects` (bool getter, default false) and `Future<void> setCalmEffects(bool value)`, persisted under key `calmEffects`.
  - `bool comicCalm(BuildContext context, PlayerProfile profile)` in `comic_theme.dart`: true when `profile.calmEffects` or `MediaQuery.disableAnimationsOf(context)`.
  - Data classes keep only English: `Challenge.playerName/title/description`, `BallStyle.name`, `BackgroundStyle.name` (drop `*En`, `nameFor`, `titleFor`). Background display names: plain → "Comic paper", court → "Court", night → "Night city", photo → "Your photo".

- [ ] **Step 1: Write failing tests**
  - `comic_theme_test.dart`: `ComicColors.paper == Color(0xFFF4EBD6)` (and red, cyan); `ComicText.display(40).fontFamily == 'Bangers'`.
  - `profile_test.dart`: `calm effects persist` (set true, reload from same prefs → true); `old save with language ru loads` (prefs JSON containing `"language":"ru","bestScore":7` → `bestScore == 7`, no throw).
  - `game_menu_test.dart`: settings page has no `language-selector` key and shows a `Calm effects` switch that toggles `profile.calmEffects`.
- [ ] **Step 2: Run** `flutter test test/comic_theme_test.dart test/profile_test.dart test/game_menu_test.dart` → FAIL (missing symbols).
- [ ] **Step 3: Implement.** Add fonts to `pubspec.yaml`; create theme; remove language everywhere (replace every `_t('ru','en')` with the English string); add calm setting and its switch in settings (keep current settings layout for now, Task 6 restyles it); set `MaterialApp` theme `fontFamily: 'Rubik'`, no `locale`/localization delegates beyond what Material needs.
- [ ] **Step 4: Update other tests** that assert Russian text or switch language so they assert English; delete tests that only exercised the language switch.
- [ ] **Step 5: Run** `flutter test && flutter analyze` → all pass, no issues.
- [ ] **Step 6: Commit** `feat: comic theme tokens, bundled fonts, English-only UI, calm effects setting`.

### Task 2: Comic widget kit

**Files:**
- Create: `lib/ui/comic/comic_panel.dart`, `lib/ui/comic/halftone.dart`, `lib/ui/comic/misprint_text.dart`, `lib/ui/comic/burst.dart`, `lib/ui/comic/torn_paper.dart`
- Test: `test/comic_kit_test.dart`

**Interfaces:**
- Consumes: Task 1 `ComicColors`, `ComicText`, `ComicMetrics`.
- Produces:
  - `ComicPanel({Key? key, required Widget child, Color color = ComicColors.paper, double rotation = 0 /*degrees*/, Color shadowColor = ComicColors.ink, Color? secondShadow, EdgeInsets padding = EdgeInsets.zero, VoidCallback? onTap, String? semanticLabel})` — draws border + hard shadow; when `onTap` is set it is a button (Semantics button, InkWell-free press: shifts by (3,3) while pressed, min 48×48 hit area).
  - `HalftoneBox({required Color color, double spacing = 9, double dotFraction = 0.28, BoxShape shape = BoxShape.rectangle, double opacity = 1})` — painter draws a dot grid; the pattern is recorded once into a `ui.Picture` per (color, spacing, fraction) and reused.
  - `MisprintText(String text, {required TextStyle style, Color left = ComicColors.red, Color right = ComicColors.blue, Offset offset = const Offset(5, 3), int glitchSlices = 0})` — main text with offset colored copies; `glitchSlices` 0–2 adds horizontally shifted clipped slices (logo uses 2).
  - `StarBurst({double width, double height, Color fill = ComicColors.yellow, Widget? child})` — 16-point burst with ink outline, `child` centered both axes (fixes the off-center SWISH!).
  - `SoundWord(String word, {double size = 40, Color color = ComicColors.red, double rotation = -8})` — Bangers with ink stroke.
  - `TornPaperClipper extends CustomClipper<Path>` — jagged top/bottom edges, deterministic (seeded) so goldens are stable.
- [ ] **Step 1: Write failing tests** — `ComicPanel with onTap is a semantic button and calls onTap`; `ComicPanel hit area is at least 48x48`; `StarBurst centers its child` (child center == burst center within 0.5 px); `MisprintText renders text once for semantics` (`find.bySemanticsLabel('LACTUS')` finds one); `HalftoneBox paints without error at 0 size`.
- [ ] **Step 2: Run** `flutter test test/comic_kit_test.dart` → FAIL.
- [ ] **Step 3: Implement** the five files.
- [ ] **Step 4: Run** `flutter test test/comic_kit_test.dart && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat: comic widget kit`.

### Task 3: Physics upgrade (spin, friction, drag, contact events)

**Files:**
- Modify: `lib/config/game_config.dart`, `lib/game_core/game_session.dart`, `lib/game/hoop_flick_game.dart` (only: read `core.ball.angle` instead of `_ballRotation`)
- Test: new `test/physics_spin_test.dart`; update `test/hoop_core_test.dart` where it pins the old 0.98 damping

**Interfaces:**
- Produces:
  - `Ball.angle` (double, radians, world y-up, CCW positive) and `Ball.spin` (double, rad/s).
  - `enum ContactKind { rim, underside, wall }`
  - `class ContactEvent { final double time; final Vec2 normal; final double speed; final ContactKind kind; }`
  - `GameSession.lastContact` (`ContactEvent?`, cleared on `reset()` and on release).
  - GameConfig (new): `launchBackspin = 8.0`, `rimFriction = 0.35`, `wallFriction = 0.25`, `airDrag = 0.0015`, `airSpinDecay = 0.3`, `netSpinDecay = 8.0`. Remove `rimTangentialDamping` and `ballSpin`.
- Physics (per fixed step, in `_step`):
  1. `v -= (0, g·dt)`; then drag: `v -= v * (airDrag · |v| · dt)`; `spin *= exp(-airSpinDecay·dt)`; `angle += spin·dt`.
  2. Contact with unit normal n (rim point, underside, wall; wall normal is (±1, 0)): `t = (-n.y, n.x)`; `vn = v·n`; only if `vn < 0`: `Jn = -(1 + e)·vn` (e = rimRestitution or wallRestitution), `vRel = v·t − spin·r`, `Jt = clamp(−0.4·vRel, −μ·Jn, μ·Jn)`, `v = v + n·Jn + t·Jt`, `spin = spin − 1.5·Jt / r` (r = ballRadius). Record `lastContact`.
  3. Release: `spin = −sign(v.x)·launchBackspin` (0 when v.x == 0), angle kept.
  4. Caught state: `spin *= exp(-netSpinDecay·dt)`, `angle += spin·dt` each tick.
  - `previewTrajectory` must use the same `_step` (it already does) so drag is included.
- [ ] **Step 1: Write failing tests** (`physics_spin_test.dart`):
  - `release adds backspin against horizontal travel`: drag that launches right → `ball.spin == -8`.
  - `sliding contact transfers spin`: ball with v=(6,−10), spin 0 hits a rim point whose normal is (0,1) → after contact `spin < 0` and `|v.x| < 6`.
  - `friction never adds energy`: 200 random contacts (seeded) with spin in [−200,200] → kinetic+rotational energy after ≤ before + 1e-9 (E = ½v² + ½·(2/3)r²·spin²).
  - `stays finite at extremes`: spin ±200, v=(0,−vMax) onto rim point → all values finite.
  - `air drag shortens a straight-up shot`: apex height with drag < v²/(2g).
  - `preview matches flight`: for a fixed drag, first 9 preview points equal simulated positions at the same ticks (|Δ| < 1e-9).
  - `spin decays in the net`: after catch + 1 s, `|spin| < 0.01`.
  - `lastContact records a wall bounce` with kind `wall` and normal (1,0) at the left wall.
- [ ] **Step 2: Run** `flutter test test/physics_spin_test.dart` → FAIL.
- [ ] **Step 3: Implement** as above.
- [ ] **Step 4: Run full suite.** Where an existing `hoop_core_test` case pins the old damping exactly, change the expectation to the new model and add a one-line comment with the reason. Rules-level tests (scoring, sensors, catch, spawn, determinism) must pass unchanged.
- [ ] **Step 5: Run** `flutter test && flutter analyze` → PASS. Also `dart run scripts/benchmark_game_core.dart` must still complete.
- [ ] **Step 6: Commit** `feat: spin, contact friction and air drag in the physics core`.

### Task 4: Comic game renderer + hit-stop

**Files:**
- Modify: `lib/game/hoop_flick_game.dart`, `lib/config/game_config.dart` (render constants)
- Create: `lib/game/ball_motion.dart` (pure functions)
- Test: new `test/ball_motion_test.dart`, `test/hit_stop_test.dart`

**Interfaces:**
- Consumes: Task 3 `Ball.angle`, `Ball.spin`, `GameSession.lastContact`, `ContactKind`; Task 1 `ComicColors`.
- Produces:
  - `({double stretch, double angle}) stretchFor(Vec2 velocity)` — stretch along velocity = `1 + 0.25·clamp(|v|/vMax, 0, 1)`, area-preserving (cross axis `1/stretch`); angle = atan2(v.y, v.x).
  - `double squashFor({required double sinceContact, required double impactSpeed})` — 0.15 max squash along the contact normal for `sinceContact < 2/60` s scaled by `impactSpeed/vMax`, else 0.
  - `double aimSquash(double strength)` = `0.15·strength`.
  - `HoopFlickGame.hitStopRemaining` (double seconds); `HoopFlickGame.calmEffects` (bool, set by the screen); `HoopFlickGame.shakeOffset` (Offset in px, zero when calm).
  - GameConfig: `hitStopTime = 0.06`, `shakeAmplitude = 4.0` (px), `shakeTime = 0.18`, `ghostCount = 3`.
- Rendering (inside existing `render`): rims as ink ellipse (stroke 0.18) with red inner line, net strands ink; ball drawn with its sprite rotated by `ball.angle`, scaled by stretch/squash; 3 ghost copies (magenta, cyan alpha 0.35) behind the ball spaced by `velocity·(1/60 s)` while flying; aim dots drawn three times (red offset −0.05 u, blue +0.05 u, ink on top); next hoop drawn as dashed ink ellipse; while flying after a miss (state gameOver approach) ball saturation drops — draw with a grayscale `ColorFilter` once `ball.position.y < cameraBottom`.
- Hit-stop: when `core.awardTime` changes to a new value, set `hitStopRemaining = hitStopTime`; while > 0, `update` decrements it and does not call `core.update`. Calm keeps hit-stop. Rim/wall contact with speed > 6 starts shake (skipped when calm).
- [ ] **Step 1: Write failing tests** — `ball_motion_test.dart`: `stretchFor(Vec2(0,0)).stretch == 1`; `stretchFor(Vec2(vMax,0)).stretch == 1.25`; `squashFor(sinceContact: 0.05, impactSpeed: 20) == 0`; `aimSquash(1) == 0.15`. `hit_stop_test.dart`: after a scored catch, the next `update(0.03)` leaves `core.simulationTime` unchanged and `update(0.05)` resumes; with `calmEffects = true` `shakeOffset == Offset.zero` after a hard rim hit.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test && flutter analyze` → PASS (existing `hoop_widget_test`, `input_widget_test`, `catch` tests green).
- [ ] **Step 5: Commit** `feat: comic renderer with squash, stretch, ghosts and hit-stop`.

### Task 5: Gameplay HUD, sound words, BONK panel, glitch shader

**Files:**
- Create: `lib/ui/hud/power_meter.dart`, `lib/ui/hud/sound_word_layer.dart`, `lib/ui/hud/round_over_panel.dart`, `lib/ui/effects/glitch_overlay.dart`, `shaders/glitch.frag`
- Modify: `lib/ui/game_screen.dart`, `pubspec.yaml` (`shaders: - shaders/glitch.frag`)
- Test: new `test/hud_test.dart`; update `test/widget_test.dart`, `test/challenge_flow_test.dart` as needed

**Interfaces:**
- Consumes: Tasks 1–4 (`ComicPanel`, `MisprintText`, `StarBurst`, `SoundWord`, `comicCalm`, `HoopFlickGame.shakeOffset`, `GameSession.lastContact`, `lastAward`, `strength`, `rimTouched`).
- Produces:
  - `PowerMeter({required double strength})` — 10 segments; filled = `(strength·10).round()`; segments 1–3 cyan, 4–6 yellow, 7–10 red, empty `0xFF3A3A3A`; label `POWER` and `NN/10` in PressStart2P 9 px; pixel border (stepped box-shadows), key `power-meter`. Shown only while aiming.
  - `soundWordFor({required ShotAward? award, required bool missAfterRim, required bool strongLaunch}) -> String?` — `award.bounce` → `BANK!`, award clean → `SWISH!`, `missAfterRim` → `CLANK!`, `strongLaunch` (strength ≥ 0.8 at release) → `WHOOSH!`, else null.
  - `SoundWordLayer` — shows the word in a `StarBurst` with elastic pop (scale 0 → 1.2 → 1 over 250 ms), auto-hides after `GameConfig.feedbackTime`.
  - `RoundOverPanel({required int score, required bool newBest})` — key `round-over`, "BONK!" `MisprintText`, `SCORE n`, marker "tap to retry", NEW RECORD! stamp when `newBest`; non-blocking (`IgnorePointer`), dropped in over the lower half on `GameState.gameOver`; hidden in challenges (challenge result shows instead).
  - `GlitchOverlay({required bool active, required bool calm, required Widget child})` — loads `FragmentProgram.fromAsset('shaders/glitch.frag')` once; when active for 200 ms applies slice tear + RGB split via `ImageFilter.shader`; on load failure or `calm` uses fallback: 3 shifted colored bars (non-calm) or a 200 ms fade (calm).
  - HUD: score = `MisprintText` Bangers 120 white fill with ink stroke, key `game-score` kept, `STREAK ×n` tag when `scoring.perfectStreak ≥ 2`; `shot-feedback` now renders `PERFECT ×n +p` / `BANK! +p` sticker (keep key); pause button = `ComicPanel` with key `pause-game`.
- [ ] **Step 1: Write failing tests** (`hud_test.dart`): power meter at strength 0.78 shows 8 filled segments and text `08/10`; `soundWordFor` table (bounce→BANK!, clean→SWISH!, missAfterRim→CLANK!, strong→WHOOSH!, none→null); `round-over` appears after gameOver in Classic and not in a challenge; `GlitchOverlay` with failing loader and `calm: false` shows fallback bars without throwing; with `calm: true` no bars.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement**; shader: uniforms `uSize` (vec2), `uTime` (float), `uStrength` (float), sampler `uTexture`; 6 horizontal bands offset by `sin(band·12.9 + uTime·40)·0.03·uStrength`, red channel sampled at +0.006, blue at −0.006.
- [ ] **Step 4: Run** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat: comic HUD, 8-bit power meter, sound words, round-over panel, glitch shader`.

### Task 6: Main menu, pause, settings

**Files:**
- Modify: `lib/ui/game_menu.dart` (`_home`, `_pause`, `_settings`, shared `_header`, `_iconButton`, `_tile`); may extract to `lib/ui/menu/home_page.dart`, `pause_page.dart`, `settings_page.dart`
- Test: `test/game_menu_test.dart`, `test/menu_flow_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces (layout per spec "Screens"):
  - Home: paper background with halftone circle, torn magenta strip behind logo, night skyline halftone at the bottom, settings + records `ComicPanel` icon buttons, BEST sticker with tape, tag `HOOP-VERSE 07`, `MisprintText('LACTUS', glitchSlices: 2)` Bangers 96, hoop + `StarBurst(child: SoundWord('SWISH!'))` centered, ball with ghost trail, marker note `tap anywhere to play` with an arrow curving right toward the buttons, panels BALL (blue), CHALLENGES (red), BACKGROUND (yellow, second shadow cyan). Empty-space tap still calls `onPlay`.
  - Pause: `PAUSED` misprint (yellow fill), marker line `the multiverse can wait…`, `SCORE n` sticker (key `pause-score`), RESUME (red, big), MY BALL (blue), SCORES (yellow), MAIN MENU (white).
  - Settings: header with back panel, rows SOUND, VIBRATION, CALM EFFECTS (subtitle `Softer glitch and no screen flashes`) as panels with comic ON/OFF switches (`Switch` semantics), `Photo credits` marker link (key `photo-credits`), `LACTUS v2.0`.
- [ ] **Step 1: Update/extend tests**: home shows `HOOP-VERSE 07` and `tap anywhere to play`; tapping empty space still starts play; pause buttons reach callbacks; settings switches toggle profile (sound, vibration, calm); 360×640 double-text no-overflow test covers these pages.
- [ ] **Step 2: Run** → FAIL on new text.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat: comic main menu, pause and settings`.

### Task 7: Challenges, my ball, background, high scores, challenge result, game background

**Files:**
- Modify: `lib/ui/game_menu.dart` (or extracted `lib/ui/menu/*_page.dart`), `lib/ui/game_screen.dart` (challenge result), `lib/ui/game_background.dart`
- Test: `test/game_menu_test.dart`, `test/challenge_flow_test.dart`, `test/background_photo_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces:
  - Challenges: header `CHALLENGES` + marker `pick a legend, beat their record`; each card a `ComicPanel` (purple `0xFF6A2FB3` for kobe, blue, red, then cycle) with `ISSUE #<jersey>` tag, name Bangers 30, title, goal, `ACCEPT` yellow panel button (keeps key `challenge-<id>` on the tappable), portrait grayscale + color multiply + halftone overlay on the right 48 %; `90 SEC`/`60 SEC` sticker for timed ones; `COMPLETED!` stamp when completed this session. Photo credits link kept.
  - My ball: header `MY BALL`; hero panel (night) with yellow `StarBurst`, speed lines, selected ball image with magenta/cyan drop copies and its name sticker, marker `same physics, new style`; 3×3 grid of panels, selected = yellow + red `ON!` sticker.
  - Background: header `BACKGROUND` + marker `choose your universe`; 2×2 cards Comic paper / Night city / Court / Your photo (dashed, `from gallery`, keeps loading state); note line `Your photo gets the comic treatment: halftone dots and an ink tint, so the court stays readable.`
  - High scores: header `HIGH SCORES`, `ON THIS PHONE`; #1 big yellow panel with misprint score; rows `#n`, score, `PTS` as tilted strips (keys `record-<index>` kept); empty state `Your first record awaits` with burst.
  - Challenge result: comic page, `COMPLETED!` or `TRY AGAIN` misprint, score sticker (key `challenge-result-score`), retry and home panels; key `challenge-result`.
  - `GameBackground`: plain → paper + halftone dots (no photo); night → night `0xFF1B1F4A` + halftone skyline in magenta; court → existing photo with paper-tinted halftone overlay; photo → user photo + ink tint + halftone (key `custom-photo-background` kept). `HoopFlickGame.darkBackground` true for night.
- [ ] **Step 1: Update/extend tests**: challenge card shows `ISSUE #24` and `ACCEPT`; selecting a ball shows `ON!` on it; background names are the four new names; records page empty state text; challenge result keys and actions; 360×640 double-text no-overflow for all pages.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat: comic challenges, ball, background, records and result screens`.

### Task 8: README screenshots text and release APK

**Files:**
- Modify: `README.md` (feature text: English only, new look, physics notes; remove language claims and the RU badge), `pubspec.yaml` version `2.0.0+2`
- Output: `build/app/outputs/flutter-apk/app-release.apk`

- [ ] **Step 1: Run** `flutter test && flutter analyze` → all pass.
- [ ] **Step 2: Build** `flutter build apk --release` (Android SDK at `/opt/android-sdk`) → `Built build/app/outputs/flutter-apk/app-release.apk`.
- [ ] **Step 3: Commit** `docs: README for the comic redesign; bump to 2.0.0`.
