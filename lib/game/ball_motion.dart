import 'dart:math' as math;

import '../config/game_config.dart';
import '../game_core/game_session.dart';

/// Maximum extra length along the velocity at [GameConfig.vMax].
const _maxStretch = 0.25;

/// Maximum squash along a contact normal or the pull axis.
const _maxSquash = 0.15;

/// A contact squash lasts two 60 fps frames.
const _squashWindow = 2 / 60;

/// Stretch factor along the velocity (the cross axis uses `1 / stretch`) and
/// the velocity angle in the world frame.
({double stretch, double angle}) stretchFor(Vec2 velocity) {
  final speed = (velocity.length / GameConfig.vMax).clamp(0.0, 1.0);
  return (
    stretch: 1 + _maxStretch * speed,
    angle: math.atan2(velocity.y, velocity.x),
  );
}

/// Squash amount along the contact normal, `0` outside the two-frame window.
double squashFor({required double sinceContact, required double impactSpeed}) {
  if (sinceContact < 0 || sinceContact >= _squashWindow) return 0;
  return _maxSquash * (impactSpeed / GameConfig.vMax).clamp(0.0, 1.0);
}

/// Squash along the pull direction while aiming.
double aimSquash(double strength) => _maxSquash * strength;
