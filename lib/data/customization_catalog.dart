import '../game_core/ball_power.dart';
import '../game_core/worlds.dart';
import 'app_language.dart';

class BallStyle {
  const BallStyle(
    this.id,
    this.name,
    this.nameEn,
    this.power,
    this.powerEn, {
    this.winged = false,
    this.world,
  });

  final String id;
  final String name;
  final String nameEn;

  /// What it can do that the others cannot, in one line. The rules are in
  /// `BallPower`.
  final String power;
  final String powerEn;

  /// Seconds its power takes to recharge; 0 for one that is always on.
  int get cooldown => (BallPower.of(id)?.cooldown ?? 0).round();

  /// The world to pass to open it; null for a ball that is always open.
  final WorldId? world;

  /// Flaps a pair of feathered wings while it flies.
  final bool winged;

  String nameFor(AppLanguage language) => language.text(name, nameEn);
  String powerFor(AppLanguage language) => language.text(power, powerEn);

  /// The pixel-art sprite sheet made by tool/pixel_balls.py: 16 turns of
  /// the ball across, resting and two squash rows down.
  String get sheet => 'assets/images/pixel_balls/$id.png';

  /// Four flaps of the wings of a [winged] ball.
  String get wings => 'assets/images/pixel_balls/${id}_wings.png';

  /// The resting ball enlarged 8 times, for the menu.
  String get asset => 'assets/images/pixel_balls/${id}_icon.png';
}

/// Whether a ball opens when its world has been passed. With `false` every
/// ball is open from the start; the admin panel can switch it on the phone.
const ballsOpenByWorlds = true;

const ballStyles = <BallStyle>[
  BallStyle(
    'classic',
    'Классика',
    'Classic',
    'Серия PERFECT прощает промах.',
    'A PERFECT streak forgives a slip.',
  ),
  BallStyle(
    'graffiti',
    'Граффити',
    'Graffiti',
    'Красит острова: вернуться на свою краску можно без потери серии.',
    'Paints islands: coming back to your paint keeps the streak.',
    world: WorldId.home,
  ),
  BallStyle(
    'galaxy',
    'Космос',
    'Galaxy',
    'Три броска подряд с лунной гравитацией.',
    'Three throws in a row in Moon gravity.',
    world: WorldId.moon,
  ),
  BallStyle(
    'lava',
    'Лава',
    'Lava',
    'Отскакивает от лавы вверх. Горящие острова держатся вдвое дольше.',
    'Bounces up off lava. Burning islands hold twice as long.',
    world: WorldId.fire,
  ),
  BallStyle(
    'ice',
    'Лёд',
    'Ice',
    'Не замерзает. Треснувшие острова держатся вдвое дольше.',
    'Never freezes. Cracked islands hold twice as long.',
    world: WorldId.ice,
  ),
  BallStyle(
    'chrome',
    'Хром',
    'Chrome',
    'Тяжёлый: ветер его почти не сносит, от камня отскакивает сильнее.',
    'Heavy: wind hardly moves it, and it bounces harder off rock.',
    world: WorldId.atlantis,
  ),
  BallStyle(
    'snake',
    'Змеиная кожа',
    'Snakeskin',
    'Цепляется за край острова и не скатывается.',
    'Grips the edge of an island and never rolls off.',
    world: WorldId.sun,
  ),
  BallStyle(
    'airless',
    'Соты',
    'Airless',
    'Пружинит: бросок в первую секунду после приземления сильнее.',
    'Springy: a throw within a second of landing is stronger.',
    world: WorldId.olympus,
  ),
  BallStyle(
    'retro',
    'Ретро',
    'Retro',
    'После падения возвращается туда, откуда был последний бросок.',
    'A fall is rewound to where the last throw was made.',
    world: WorldId.sands,
  ),
  BallStyle(
    'golden',
    'Крылатый',
    'Winged',
    'Взмахивает крыльями: ещё один бросок прямо в полёте.',
    'Flaps its wings: one more throw in mid-air.',
    winged: true,
    world: WorldId.stadium,
  ),
];

class BackgroundStyle {
  const BackgroundStyle(
    this.id,
    this.name,
    this.nameEn,
    this.asset,
    this.color,
  );

  final String id;
  final String name;
  final String nameEn;

  String nameFor(AppLanguage language) => language.text(name, nameEn);
  final String? asset;
  final int color;
}

const backgroundStyles = <BackgroundStyle>[
  // The painted sky of Pixel Lands; the game draws it itself.
  BackgroundStyle(
    'islands',
    'Острова',
    'Islands',
    'assets/worlds/home.jpg',
    0xFF4C9AE2,
  ),
  BackgroundStyle('plain', 'Светлый', 'Light', null, 0xFFE8E8E8),
  BackgroundStyle(
    'court',
    'Площадка',
    'Court',
    'assets/backgrounds/court.png',
    0xFFE8E8E8,
  ),
  BackgroundStyle(
    'night',
    'Вечерняя игра',
    'Night court',
    'assets/backgrounds/court.png',
    0xFF202936,
  ),
];
