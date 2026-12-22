import 'dart:math' as math;

import '../config/game_config.dart';
import 'chasers.dart';
import 'game_session.dart' show Vec2;

/// The point of the arena under pixel ([x], [y]) of the stadium's picture.
Vec2 arenaPoint(double x, double y) =>
    Vec2(x / arenaPixels, GameConfig.arenaHeight - y / arenaPixels);

/// Pixels of the stadium's picture to a world unit.
const arenaPixels = 1344 / GameConfig.arenaWidth;

enum LooseBallKind {
  /// Worth points to whoever flies into it.
  red(speed: 2.6),

  /// The winged one: faster, and worth more.
  gold(speed: 3.8),

  /// The spiked iron one: it knocks the ball away, and no wizard wants it.
  iron(speed: 3.0);

  const LooseBallKind({required this.speed});

  /// About how fast it flies.
  final double speed;

  bool get prey => this != iron;
}

/// A ball of the Wizard Stadium that flies about on its own. It starts where
/// the picture has it, darts off in a new direction every moment and shies
/// away from wizards, who hunt it.
class LooseBall {
  LooseBall({required this.kind, required this.position});

  final LooseBallKind kind;
  Vec2 position;
  Vec2 velocity = const Vec2.zero();

  /// Where it is heading, and until when.
  Vec2 _heading = const Vec2.zero();
  double _headingUntil = double.negativeInfinity;

  /// When the player's ball last took it, and where: it is gone for
  /// [GameConfig.looseBallBack] seconds.
  double takenAt = double.negativeInfinity;
  Vec2 takenFrom = const Vec2.zero();

  /// The wizard who has caught it and flies about with it, since when, and
  /// when one last let it go.
  Chaser? holder;
  double heldSince = double.negativeInfinity;
  double freedAt = double.negativeInfinity;

  bool present(double time) => time >= takenAt + GameConfig.looseBallBack;

  /// Whether the player's ball can touch it.
  bool free(double time) => holder == null && present(time);

  /// Whether a wizard may go after it.
  bool hunted(double time) =>
      kind.prey && free(time) && time >= freedAt + GameConfig.looseBallHead;

  /// One tick of [dt] seconds of its flight at [time].
  void fly(double time, double dt, math.Random random, List<Chaser> wizards) {
    if (holder case final wizard?) {
      position = wizard.position + const Vec2(0, -GameConfig.arenaBallRadius);
      velocity = wizard.velocity;
      if (time - heldSince < GameConfig.looseBallHeld) return;
      // Out of the wizard's hands again.
      holder = null;
      freedAt = time;
      _headingUntil = time;
    }
    if (time >= _headingUntil) {
      final angle = random.nextDouble() * 2 * math.pi;
      final speed = kind.speed * (0.7 + random.nextDouble() * 0.6);
      _heading = Vec2(math.cos(angle), math.sin(angle)) * speed;
      _headingUntil = time + 0.25 + random.nextDouble() * 0.8;
    }
    var want = _heading;
    if (kind.prey) {
      for (final wizard in wizards) {
        final away = position - wizard.position;
        final apart = away.length;
        if (apart < 1e-6 || apart > 1.4) continue;
        want = want + away * ((1.4 - apart) * 2.2 / apart);
      }
    }
    final steer = want - velocity;
    final most = 14 * dt;
    velocity =
        velocity +
        (steer.length > most ? steer * (most / steer.length) : steer);
    position = position + velocity * dt;
    // Off the edges of the arena, and well over the grass.
    const left = 0.6;
    const right = GameConfig.arenaWidth - 0.6;
    const low = GameConfig.arenaGround + 0.9;
    const high = GameConfig.arenaHeight - 0.8;
    if (position.x < left || position.x > right) {
      final inwards = position.x < left ? 1 : -1;
      position = Vec2(position.x.clamp(left, right), position.y);
      velocity = Vec2(velocity.x.abs() * inwards, velocity.y);
      _heading = Vec2(_heading.x.abs() * inwards, _heading.y);
    }
    if (position.y < low || position.y > high) {
      final inwards = position.y < low ? 1 : -1;
      position = Vec2(position.x, position.y.clamp(low, high));
      velocity = Vec2(velocity.x, velocity.y.abs() * inwards);
      _heading = Vec2(_heading.x, _heading.y.abs() * inwards);
    }
  }
}

/// The balls where the picture has them.
List<LooseBall> looseBallsAsPainted() => [
  LooseBall(kind: LooseBallKind.red, position: arenaPoint(518.5, 290.5)),
  LooseBall(kind: LooseBallKind.red, position: arenaPoint(700.5, 363.5)),
  LooseBall(kind: LooseBallKind.gold, position: arenaPoint(688.5, 231)),
  LooseBall(kind: LooseBallKind.iron, position: arenaPoint(716, 312)),
];

/// Where the five wizards are in the picture, and which way they face.
final wizardSpots = [
  (at: arenaPoint(635.5, 241.5), facing: 1),
  (at: arenaPoint(554.5, 334.5), facing: 1),
  (at: arenaPoint(492.5, 435.5), facing: 1),
  (at: arenaPoint(810.5, 287.5), facing: -1),
  (at: arenaPoint(787.5, 377.5), facing: -1),
];
