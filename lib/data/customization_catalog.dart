import 'app_language.dart';

class BallStyle {
  const BallStyle(this.id, this.name, this.nameEn, this.asset);

  final String id;
  final String name;
  final String nameEn;

  String nameFor(AppLanguage language) => language.text(name, nameEn);
  final String asset;
}

const ballStyles = <BallStyle>[
  BallStyle('classic', 'Классика', 'Classic', 'assets/images/basketball.png'),
  BallStyle(
    'graffiti',
    'Граффити',
    'Graffiti',
    'assets/images/balls/graffiti.png',
  ),
  BallStyle('galaxy', 'Космос', 'Galaxy', 'assets/images/balls/galaxy.png'),
  BallStyle('lava', 'Лава', 'Lava', 'assets/images/balls/lava.png'),
  BallStyle('ice', 'Лёд', 'Ice', 'assets/images/balls/ice.png'),
  BallStyle('chrome', 'Хром', 'Chrome', 'assets/images/balls/chrome.png'),
  BallStyle(
    'snake',
    'Змеиная кожа',
    'Snakeskin',
    'assets/images/balls/snake.png',
  ),
  BallStyle('airless', 'Соты', 'Airless', 'assets/images/balls/airless.png'),
  BallStyle('retro', 'Ретро', 'Retro', 'assets/images/balls/retro.png'),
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
