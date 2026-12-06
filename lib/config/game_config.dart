/// Gameplay values use world units (u) and seconds; this file stays pure Dart.
abstract final class GameConfig {
  static const worldWidth = 10.0;
  static const ballRadius = 0.40;
  static const rimPointRadius = 0.12;
  static const hoopOpening = 1.9;
  static const netDepth = 0.9;
  static const gravity = 28.0;
  static const vMax = 22.0;
  static const maxDrag = 3.0;
  static const minDrag = 0.25;
  static const wallRestitution = 0.85;
  static const rimRestitution = 0.55;
  static const rimFriction = 0.35;
  static const wallFriction = 0.25;
  static const launchBackspin =
      8.0; // rad/s backspin: +sign(v.x) in y-up, CCW-positive.
  static const airDrag = 0.0015; // Quadratic, per unit speed per second.
  static const airSpinDecay = 0.3; // 1/s in flight.
  static const netSpinDecay = 8.0; // 1/s while held in a net.
  static const collisionEpsilon = 1e-9;
  static const fixedDt = 1 / 120;
  static const previewDots = 9;
  static const previewStep = 0.06;
  static const hoopGapMin = 4.2;
  static const hoopGapMax = 6.2;
  static const hoopHorizontalGapMin = 3.0;
  static const hoopSideZoneWidth = 1.4;
  static const cameraAnchor = 0.25;
  static const cameraTime = 0.45;
  static const perfectBase = 2;
  static const bounceBonus = 1;
  static const straightenOnCatch = true;

  static const deathMargin = 1.0;
  static const aimStretch = 0.5;
  static const previewDotRadius = 0.075;
  static const previewOpacity = 0.7;
  static const debugInput = bool.fromEnvironment('HOOPFLICK_DEBUG');
  static const debugEventLimit = 4;
  static const debugFontSize = 11.0;
  static const debugPadding = 8.0;
  static const debugBackgroundColor = 0xE6FFFFFF;

  static const initialLaunchX = 2.5;
  static const initialTargetX = 8.0;
  static const hoopXMin = 1.8;
  static const hoopXMax = 8.2;
  static const hoopTopMargin = 1.0;
  static const catchSettleTime = 0.24;
  static const catchSpringRate = 28.0;
  static const ghostOpacity = 0.45;
  static const hoopAppearTime = 0.3;
  static const hoopAppearOffset = 0.6;
  static const rimPulseAmount = 0.08;
  static const netStretchAmount = 0.45;
  static const netSwayAmount = 0.20;
  static const hoopSwayTiltMax = 0.4; // Radians; visual flex while held.
  static const netSpringFrequency = 18.0;
  static const netSpringDecay = 7.0;
  static const feedbackTime = 1.0;

  /// Release strength from which a launch says WHOOSH!.
  static const strongLaunch = 0.8;
  static const feedbackSize = 22.0;
  static const ballSeatDepth = 0.5;
  static const netStrands = 5;
  static const rimEllipseHeight = 0.42;
  static const rimStroke = 0.18;
  static const netStroke = 0.045;
  static const ballSpriteInset = 0.035;
  static const backgroundColor = 0xFFE8E8E8;
  static const rimColor = 0xFFE8322A; // ComicColors.red.
  static const rimBackColor = 0xFFE8322A; // ComicColors.red; ink depth only.
  static const textColor = 0xFF757575;
  static const scoreColor = 0x26000000;
  static const hudPadding = 24.0;
  static const labelSize = 12.0;
  static const scoreSize = 112.0;

  // Comic render layer.
  static const hitStopTime = 0.06;
  static const shakeAmplitude = 4.0; // Pixels.
  static const shakeTime = 0.18;
  static const shakeMinSpeed = 6.0;
  static const ghostCount = 3;
  static const ghostTrailOpacity = 0.35;
  static const inkRimInnerStroke = 0.06;
  static const aimDotOffset = 0.05;
  static const dashLength = 0.22;
}
