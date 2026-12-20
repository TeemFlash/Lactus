import 'app_language.dart';

class BallStyle {
  const BallStyle(this.id, this.name, this.nameEn, {this.winged = false});

  final String id;
  final String name;
  final String nameEn;

  /// Flaps a pair of feathered wings while it flies.
  final bool winged;

  String nameFor(AppLanguage language) => language.text(name, nameEn);

  /// The pixel-art sprite sheet made by tool/pixel_balls.py: 16 turns of
  /// the ball across, resting and two squash rows down.
  String get sheet => 'assets/images/pixel_balls/$id.png';

  /// Four flaps of the wings of a [winged] ball.
  String get wings => 'assets/images/pixel_balls/${id}_wings.png';

  /// The resting ball enlarged 8 times, for the menu.
  String get asset => 'assets/images/pixel_balls/${id}_icon.png';
}

const ballStyles = <BallStyle>[
  BallStyle('classic', 'Классика', 'Classic'),
  BallStyle('graffiti', 'Граффити', 'Graffiti'),
  BallStyle('galaxy', 'Космос', 'Galaxy'),
  BallStyle('lava', 'Лава', 'Lava'),
  BallStyle('ice', 'Лёд', 'Ice'),
  BallStyle('chrome', 'Хром', 'Chrome'),
  BallStyle('snake', 'Змеиная кожа', 'Snakeskin'),
  BallStyle('airless', 'Соты', 'Airless'),
  BallStyle('retro', 'Ретро', 'Retro'),
  BallStyle('golden', 'Крылатый', 'Winged', winged: true),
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
