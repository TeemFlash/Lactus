import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/ball_motion.dart';
import 'package:hoop_flick/game_core/game_session.dart';

void main() {
  test('stretch is 1 at rest and 1.25 at vMax', () {
    expect(stretchFor(const Vec2(0, 0)).stretch, 1);
    expect(stretchFor(const Vec2(GameConfig.vMax, 0)).stretch, 1.25);
    expect(stretchFor(const Vec2(0, 3 * GameConfig.vMax)).stretch, 1.25);
  });

  test('stretch angle follows the velocity', () {
    expect(stretchFor(const Vec2(0, 5)).angle, closeTo(1.5707963, 1e-6));
  });

  test('squash lasts two frames and scales with impact speed', () {
    expect(squashFor(sinceContact: 0.05, impactSpeed: 20), 0);
    expect(
      squashFor(sinceContact: 0, impactSpeed: GameConfig.vMax),
      closeTo(0.15, 1e-12),
    );
    expect(
      squashFor(sinceContact: 0.01, impactSpeed: GameConfig.vMax / 2),
      closeTo(0.075, 1e-12),
    );
    expect(squashFor(sinceContact: -0.01, impactSpeed: 20), 0);
  });

  test('aim squash grows with strength', () {
    expect(aimSquash(1), 0.15);
    expect(aimSquash(0), 0);
  });
}
