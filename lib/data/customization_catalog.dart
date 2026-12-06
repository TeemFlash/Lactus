class BallStyle {
  const BallStyle(this.id, this.name, this.asset);

  final String id;
  final String name;
  final String asset;
}

const ballStyles = <BallStyle>[
  BallStyle('classic', 'Classic', 'assets/images/basketball.png'),
  BallStyle('graffiti', 'Graffiti', 'assets/images/balls/graffiti.png'),
  BallStyle('galaxy', 'Galaxy', 'assets/images/balls/galaxy.png'),
  BallStyle('lava', 'Lava', 'assets/images/balls/lava.png'),
  BallStyle('ice', 'Ice', 'assets/images/balls/ice.png'),
  BallStyle('chrome', 'Chrome', 'assets/images/balls/chrome.png'),
  BallStyle('snake', 'Snakeskin', 'assets/images/balls/snake.png'),
  BallStyle('airless', 'Airless', 'assets/images/balls/airless.png'),
  BallStyle('retro', 'Retro', 'assets/images/balls/retro.png'),
];

class BackgroundStyle {
  const BackgroundStyle(this.id, this.name, this.asset, this.color);

  final String id;
  final String name;
  final String? asset;
  final int color;
}

const backgroundStyles = <BackgroundStyle>[
  BackgroundStyle('plain', 'Comic paper', null, 0xFFE8E8E8),
  BackgroundStyle('court', 'Court', 'assets/backgrounds/court.png', 0xFFE8E8E8),
  BackgroundStyle(
    'night',
    'Night city',
    'assets/backgrounds/court.png',
    0xFF202936,
  ),
];
