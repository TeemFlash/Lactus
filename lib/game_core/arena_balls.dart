import '../config/game_config.dart';
import 'game_session.dart' show Vec2;

/// The point of the arena under pixel ([x], [y]) of the stadium's picture.
Vec2 arenaPoint(double x, double y) =>
    Vec2(x / arenaPixels, GameConfig.arenaHeight - y / arenaPixels);

/// Pixels of the stadium's picture to a world unit.
const arenaPixels = 1344 / GameConfig.arenaWidth;

/// A red ball painted in the air of the Wizard Stadium: worth points to
/// whoever flies through it, and again a while later.
class RedBall {
  RedBall({required this.position});

  final Vec2 position;

  /// When it was last taken.
  double takenAt = double.negativeInfinity;

  bool ready(double time) => time >= takenAt + GameConfig.redBallBack;
}

/// Where the red balls are in the picture.
final redBallSpots = [arenaPoint(518.5, 290.5), arenaPoint(700.5, 363.5)];

/// Where the spiked iron ball is in the picture.
final spikedBallSpot = arenaPoint(716, 312);

/// Where the five wizards are in the picture, and which way they face.
final wizardSpots = [
  (at: arenaPoint(635.5, 241.5), facing: 1),
  (at: arenaPoint(554.5, 334.5), facing: 1),
  (at: arenaPoint(492.5, 435.5), facing: 1),
  (at: arenaPoint(810.5, 287.5), facing: -1),
  (at: arenaPoint(787.5, 377.5), facing: -1),
];

/// The ball touches a red or the spiked ball within this distance.
const arenaBallReach = GameConfig.ballRadius + 0.2;
