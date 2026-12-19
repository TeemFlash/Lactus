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
    <a href="#portals">Portals</a> ·
    <a href="#star-challenges">Challenges</a> ·
    <a href="#your-ball-your-court">Customization</a> ·
    <a href="#run-it">Run it</a>
  </p>
</div>

The ball rests on a pixel hill under a sky full of floating islands. Pull back, use the dotted arc to judge your jump, and release. Land on the next island to score, straight or off a side wall; land in its middle to keep your PERFECT streak going. Every round grows a new sky of islands, each one generated in the style of the Pixel Lands art.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.png" width="230" alt="Lactus main menu over the pixel hill and floating islands"><br><b>01 / Step onto the hill</b></td>
    <td align="center"><img src="docs/screenshots/gameplay.png" width="230" alt="Lactus mid-climb: a score of 9 after a third PERFECT landing in a row"><br><b>02 / Keep the streak</b></td>
    <td align="center"><img src="docs/screenshots/challenges.png" width="230" alt="Kobe Bryant and Stephen Curry challenge cards with portraits"><br><b>03 / Accept the challenge</b></td>
  </tr>
</table>

## How to play

| Step | Action | What happens |
| --- | --- | --- |
| Start | Tap anywhere outside the buttons on the main menu | Classic begins on the hill; a pulsing TAP TO PLAY replaces a Play button |
| Aim | Touch anywhere and pull back | The dotted arc previews the jump, wall bounces included |
| Jump | Release your finger | The ball flies the opposite way; drag distance sets the power |
| Score | Come down on a higher island | The camera rises to it and new islands appear above |
| Miss | The ball falls below the screen | A card shows the score and your best; a new drag starts another attempt |

Islands are solid from above only: the ball flies up through them and lands when it comes down. The first island always floats over open ground right of the start. Higher up, islands get narrower and further apart. Landing back on the same island, or on the hill, earns nothing and breaks the streak.

### What a landing is worth

```text
PERFECT    +2  →  +3  →  +4  →  +5 (max)
BOUNCE     +1 added to the landing's score
```

| Landing | Points |
| --- | --- |
| Middle third of a new island | PERFECT: 2 for the first, 3 for the next in a row, then 4 and 5 |
| Anywhere else on a new island | 1; the PERFECT streak resets |
| After touching a side wall in flight | A +1 BOUNCE bonus, however many bounces |
| The same island or the hill | 0; the streak resets |

Jumping over an island scores only the island you land on; the ones you skipped no longer count. A PERFECT landing off the wall earns both, so the first one scores 3. Your best score and ten best completed rounds are saved on the device.

## Portals

In a classic round, portals open at random scores: each round draws new thresholds. A portal hangs in the air beside the next island, away from the path of a plain jump, so getting in takes a deliberate throw; it closes at the next landing. Fly into it and pixel blocks cover the screen; when they clear, the ball stands on the island three above the one it jumped from. The ride is worth +3, the PERFECT streak carries on, and the islands it skipped no longer count. Challenges never open portals.

The portal is a 32-bit pixel sprite: a three-armed swirl with a bright rim, a glint running round it, sparks and an arrow bobbing above. It opens in six frames and then loops at 12 frames per second.

<p align="center">
  <img src="docs/screenshots/portal.png" width="280" alt="A purple pixel portal beside the next island with the hint to fly in and go up three islands">
  <img src="docs/screenshots/lifted.png" width="280" alt="After the portal ride: PORTAL! +3 and the score up from 24 to 27">
</p>

The game takes place in **Pixel Lands**: a pixel sky with clouds and a sun over a grassy hill with tall trees and a lantern-lit cave, from the owner's Gemini picture. The sky drifts at half the camera's speed while the hill stays put. The floating islands are generated in code in the same style: thick bumpy grass caps, soil wedges with a lit rim, hanging roots, rocks, vines, tall grass and flowers. The other worlds, Rail Rush and Comic Verse, are switched off for now; their code stays in the git history.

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

Ten ball designs: Classic, Graffiti, Galaxy, Lava, Ice, Chrome, Snakeskin, Airless, Retro, and Winged, a golden ball with feathered wings that flap in flight. Every ball is 32-bit pixel art on the same grid as the islands: 16 frames of spin, a squash on landing, and light that stays at the top left while the ball turns. The patterns and materials change; the physics stays the same.

Choose the painted islands sky, a light background, an indoor court, or its evening variant. Over the other backgrounds the hill and islands stay; only the sky changes. You can also pick a photo from your gallery: it stays on your device.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/balls.png" width="280" alt="Ball catalog: Classic, Graffiti, Galaxy, Lava, Ice, and Chrome"><br><b>Your shot, your style</b></td>
    <td align="center"><img src="docs/screenshots/settings.png" width="280" alt="Lactus settings: sound, vibration, and Russian or English language selection"><br><b>Your settings</b></td>
  </tr>
</table>

Switch between Russian and English instantly, including from the pause menu, without losing the current jump or score. Sound and vibration have separate controls. A PERFECT landing, a landing on a new island, a plain touchdown and a portal each have their own 8-bit sound and vibration.

## Interface

The menus follow four classic rules of interface design.

| Rule | What it means here |
| --- | --- |
| Hick's law: fewer choices decide faster | Home shows one prompt and three tiles. Pause leads with Resume, then Restart and Menu, then two small links |
| Fitts's law: big, close targets are quicker | The tiles sit low, in thumb reach; Resume is the biggest button; every control is at least 48 dp |
| Jakob's law: people expect what other games do | Tap to play, pause in the corner, a game over card with score and best, a standard back arrow |
| Law of proximity: related things sit together | Best score sits by the trophy, score and best share the pause header, sound and vibration share one card |

<p align="center">
  <img src="docs/screenshots/pause.png" width="280" alt="Pause menu: score 9 and best 14 at the top, a large Resume button, Restart and Menu, then My ball and High scores links">
  <img src="docs/screenshots/game-over.png" width="280" alt="Game over card with a score of 9 and a best of 14 over the island sky">
</p>

## No connection needed

The game works offline. There is no registration, advertising, in-app purchasing, or analytics. Scores, ball selection, backgrounds, and settings are stored locally. Developers need internet access to download Flutter and dependencies for the first time; players do not need it to run the built app.

## Under the hood

| Layer | Responsibility |
| --- | --- |
| Dart / `game_core` | Physics, states, landings, island layout, portals, and scoring without Flutter or Flame dependencies |
| Flame / `game` | Rendering, generated pixel islands, pixel ball and portal sprites, effects, sound, and the game loop integration |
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

Both checks were run before publication: no analyzer issues and **134 tests passed**. Coverage includes physics and wall bounces, landings from above, island generation, a bot that climbs 60 islands on 60 layouts without a miss, portals that a plain jump never enters, portal rides three islands up, scoring, launch gestures, persistence, challenge rules, language changes without resetting the round, and the pause, restart and game over screens.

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

Moving islands, obstacles, other worlds, rewarded missions, and an online leaderboard are not implemented yet. The game has not been published on Google Play or the App Store.

## Assets and rights

The logo, balls, and court were created for the project. The pixel balls and the portal are drawn from them by `tool/pixel_balls.py` and `tool/pixel_portal.py`; the Winged ball is an original design. The Pixel Lands picture comes from the owner's Gemini art, and the floating islands are generated in code in its style. Portraits retain their Wikimedia Commons licenses, and the sounds are synthesized for the game. [All sources and terms](LICENSES.md).

A separate license for reusing the project's own code has not been selected. Making this repository public does not change the licenses of third-party assets.
