<div align="center">
  <img src="assets/branding/lactus-logo.png" width="130" alt="Lactus logo: the letter L and a basketball">
  <h1>Lactus</h1>
  <p><strong>Stretch the net. Find your arc. Keep the streak.</strong></p>
  <p>A one-finger basketball arcade for Android and iOS.</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50.1-12AFEC?style=flat-square" alt="Flutter 3.50.1">
    <img src="https://img.shields.io/badge/Flame-1.38.2-FF8C00?style=flat-square" alt="Flame 1.38.2">
    <img src="https://img.shields.io/badge/Offline-Ready-606060?style=flat-square" alt="Works offline">
    <img src="https://img.shields.io/badge/Language-RU%20%2F%20EN-606060?style=flat-square" alt="Russian and English">
  </p>
  <p>
    <a href="#how-to-play">How to play</a> ·
    <a href="#star-challenges">Challenges</a> ·
    <a href="#your-ball-your-court">Customization</a> ·
    <a href="#run-it">Run it</a>
  </p>
</div>

The ball rests in the net. Pull back, use the dotted arc to judge your shot, and release. Reach the next hoop with a direct shot or a bounce off the wall. Clean baskets keep your streak alive and earn more points with every shot.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.png" width="230" alt="Lactus main menu with its logo, ball, and customization buttons"><br><b>01 / Step onto the court</b></td>
    <td align="center"><img src="docs/screenshots/gameplay.png" width="230" alt="Lactus after a successful shot: a score of 2 and the next hoop"><br><b>02 / Keep the streak</b></td>
    <td align="center"><img src="docs/screenshots/challenges.png" width="230" alt="Kobe Bryant and Stephen Curry challenge cards with portraits"><br><b>03 / Accept the challenge</b></td>
  </tr>
</table>

## How to play

| Step | Action | What happens |
| --- | --- | --- |
| Start | Tap an empty area of the main menu | Classic begins, with no separate Play button |
| Aim | Touch anywhere on the court and pull back | The net stretches; the dotted arc previews the flight and bounces |
| Shoot | Release your finger | The ball launches in the opposite direction; drag distance sets the power |
| Score | Enter the orange hoop from above | The net catches the ball, the camera moves up, and the next target appears |
| Miss | The ball falls below the court | The round ends; a new drag starts another attempt |

The court contains the hoop holding your ball, an orange target, and a gray preview of the next hoop. The hoop that catches the ball stays in place: its net launches your next shot. Returning to the launch hoop holds the ball without awarding points.

### What a clean shot is worth

```text
PERFECT    +2  →  +3  →  +4  →  +5  →  …
BOUNCE     +1 added to the shot's score
```

| Basket | Points |
| --- | --- |
| Rim contact | 1 base point + 1 BOUNCE; the PERFECT streak resets |
| No rim contact | 2 for the first, 3 for the next in a row, then 4, 5… |
| After a wall or rim bounce | A +1 bonus per shot, regardless of the number of bounces |
| Return to the launch hoop | 0; the ball settles for another shot |

A clean shot off the wall earns both PERFECT and BOUNCE. The first such shot, for example, scores 3 points. Your best score and ten best completed rounds are saved on the device.

## Portal worlds

In a classic round, portals open at random scores: each round draws new thresholds. A portal stays for one shot. Fly the ball through it and the round jumps to another world, with a transition in that world's style. The score and the hoops carry over.

- **Pixel Lands**: detailed 32-bit sandbox pixel art in daylight: a dithered blue sky, a pixel sun and clouds, tall thin trees, a grassy hill with a lantern-lit cave under its overhang, swinging vines and floating islands. The whole scene, ball and hoops included, is drawn at 240 pixels wide and scaled up without smoothing. Blocks pop in to cover the screen.
- **Rail Rush**: a warm market street seen from behind the runner: three tracks on pink paving between pastel houses with striped awnings, market shelves and graffiti, festival flags and ribbons strung overhead, and trains, spinning coins and barriers rushing towards the camera. Colored stripes dash across the screen.
- **Comic Verse**: climbing a neon canyon at night. Two skyscraper walls with windows, fire escapes, ledges, billboards and AC units are locked to the world, so every basket carries you visibly higher; the street with traffic lights and car streaks drops away below, distant towers and a halftone moon drift slowly. Hand-inked, misregistered outlines, halftone dots and hatching, neon rim light, upward speed lines, paint splatters, paper grain and glitch slices. Its portal is an animated green swirl that spreads over the screen, then the page tears open.

Away from home, other portals keep appearing. Only the original portal, the light one with your ball inside, leads back; the longer you search, the more often it shows up. A miss starts a new round at home. Challenges never open portals.

## Star challenges

Six challenges inspired by different styles of basketball. Each player has a goal; Kobe's and Dirk's challenges also have a timer. Pausing or opening a menu does not use up game time.

| Player | Challenge | Goal |
| --- | --- | --- |
| Kobe Bryant | Race for Points | Score 24 points in 90 seconds |
| Stephen Curry | Sharp Shooter | Make 5 PERFECT baskets in one round |
| Michael Jordan | Three in a Row | Make 3 PERFECT baskets in a row |
| LeBron James | All-Rounder | Make 3 PERFECT and 2 BOUNCE baskets in one round |
| Shaquille O'Neal | Rim Pressure | Score 18 points and make 3 BOUNCE baskets in one round |
| Dirk Nowitzki | Precision Under Pressure | Make 4 PERFECT baskets in 60 seconds |

<p align="center">
  <img src="docs/screenshots/challenges-more.png" width="280" alt="Shaquille O'Neal and Dirk Nowitzki challenges with portraits fading into the card backgrounds">
  <img src="docs/screenshots/challenge-play.png" width="280" alt="Dirk's challenge in play: 1 of 4 PERFECT baskets and 55 seconds remaining">
</p>

These goals were designed for Lactus. They are not real records or challenges issued by the athletes. The project is not affiliated with the NBA or the players. [Photo sources and attribution](assets/players/LICENSES.txt).

## Your ball, your court

Nine distinct ball designs: Classic, Graffiti, Galaxy, Lava, Ice, Chrome, Snakeskin, Airless, and Retro. The patterns and materials change; the physics stays the same.

Choose a light background, an indoor court, or its evening variant. You can also pick a photo from your gallery: it stays on your device.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/balls.png" width="280" alt="Ball catalog: Classic, Graffiti, Galaxy, Lava, Ice, and Chrome"><br><b>Your shot, your style</b></td>
    <td align="center"><img src="docs/screenshots/settings.png" width="280" alt="Lactus settings: sound, vibration, and Russian or English language selection"><br><b>Your settings</b></td>
  </tr>
</table>

Switch between Russian and English instantly, including from the pause menu, without losing the current shot or score. Sound and vibration have separate controls. A clean swish and a basket with rim contact use different sounds.

## No connection needed

The game works offline. There is no registration, advertising, in-app purchasing, or analytics. Scores, ball selection, backgrounds, and settings are stored locally. Developers need internet access to download Flutter and dependencies for the first time; players do not need it to run the built app.

## Under the hood

| Layer | Responsibility |
| --- | --- |
| Dart / `game_core` | Physics, states, collisions, hoop generation, and scoring without Flutter or Flame dependencies |
| Flame / `game` | Rendering, net animation, effects, sound, and the game loop integration |
| Flutter / `ui` | Menus, touch input, HUD, pause, settings, and customization |
| `data` | Player profile, ball catalog, languages, and challenge rules |
| `config` | Numeric parameters for physics and visuals |

Physics runs at a fixed step of **1/120 second**. The shot preview uses the same collision calculations as the actual flight. This is the simulation step, not a promise of 120 FPS on every device.

```text
Lactus/
├── lib/
│   ├── main.dart             App entry point
│   ├── game_core/            Pure Dart game logic
│   ├── game/                 Flame and feedback
│   ├── ui/                   Flutter screens and input
│   ├── data/                 Profile and catalogs
│   └── config/               Game parameters
├── assets/                   Logo, balls, court, portraits, and audio
├── android/                  Android project
├── ios/                      iOS project
├── test/                     Unit and widget tests
├── integration_test/         Basket and frame timing checks
├── scripts/                  Analysis and test commands
└── docs/                     Screenshots and asset provenance
```

## Run it

Requires **Flutter 3.50.1+** and **Dart 3.14+**. Verified configuration: Flutter 3.50.1, Dart 3.14.0, Flame 1.38.2. Dependency versions are pinned in `pubspec.lock`.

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

Both checks were run before publication: no analyzer issues and **132 tests passed**. Coverage includes physics and bounces, entry into a hoop from above, scoring, launch gestures, persistence, challenge rules, and language changes without resetting the round.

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
| Android | Release APK, interface, and shots on an API 34 emulator; the build was installed on a Galaxy S23 |
| iOS | Project and icons prepared; build and launch have not been verified |

Continuous hoop movement, obstacles, rewarded missions, and an online leaderboard are not implemented yet. The game has not been published on Google Play or the App Store.

## Assets and rights

The logo, balls, and court were created for the project; hoops and nets are drawn in code. Portraits retain their Wikimedia Commons licenses, and the sound recordings are CC0. [All sources and terms](LICENSES.md).

A separate license for reusing the project's own code has not been selected. Making this repository public does not change the licenses of third-party assets.
