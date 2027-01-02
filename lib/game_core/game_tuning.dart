/// What the admin panel changes in the game. Every number multiplies what
/// `GameConfig` or the rules of the world say; 1 leaves it as it is.
class GameTuning {
  const GameTuning({
    this.values = const {},
    this.immortal = false,
    this.powers = true,
  });

  /// Numbers that differ from the game's own.
  final Map<TuningKnob, double> values;

  /// Whether a fall or the lava only puts the ball back on its island.
  final bool immortal;

  /// Whether balls have powers at all.
  final bool powers;

  double operator [](TuningKnob knob) => values[knob] ?? knob.normal;

  /// Whether the game is as it was made: only then do records count.
  bool get plain => values.isEmpty && !immortal && powers;

  GameTuning withValue(TuningKnob knob, double value) => GameTuning(
    values: {
      for (final MapEntry(:key, value: old) in values.entries)
        if (key != knob) key: old,
      if (value != knob.normal) knob: value.clamp(knob.least, knob.most),
    },
    immortal: immortal,
    powers: powers,
  );

  GameTuning copyWith({bool? immortal, bool? powers}) => GameTuning(
    values: values,
    immortal: immortal ?? this.immortal,
    powers: powers ?? this.powers,
  );

  Map<String, Object?> toJson() => {
    for (final MapEntry(:key, :value) in values.entries) key.name: value,
    'immortal': immortal,
    'powers': powers,
  };

  /// Reads [toJson]; what cannot be read keeps its normal value.
  factory GameTuning.fromJson(Map<String, Object?> json) {
    var tuning = GameTuning(
      immortal: json['immortal'] == true,
      powers: json['powers'] != false,
    );
    for (final knob in TuningKnob.values) {
      if (json[knob.name] case final num value when value.isFinite) {
        tuning = tuning.withValue(knob, value.toDouble());
      }
    }
    return tuning;
  }
}

/// One number of the game, from [least] to [most] in steps of [step].
enum TuningKnob {
  gravity(0.2, 2.5, 0.1),
  throwPower(0.5, 2, 0.05),
  speed(0.25, 2, 0.05),
  islandSize(0.5, 2.5, 0.1),
  gap(0.5, 1.5, 0.05),
  cracked(0, 5, 0.25),
  crumble(0.25, 4, 0.25),
  lava(0, 3, 0.1),
  wind(0, 3, 0.1),
  points(1, 10, 1),

  /// How long the balls recharge; 0 is not at all.
  cooldown(0, 3, 0.1),
  strayPortals(0, 20, 1),
  sprintTime(0.5, 5, 0.25),

  /// Islands from one portal to the next, in the place of the mode's own;
  /// 0 leaves those.
  road(0, 30, 1, 0);

  const TuningKnob(this.least, this.most, this.step, [this.normal = 1]);

  final double least;
  final double most;
  final double step;
  final double normal;

  int get steps => ((most - least) / step).round();
}
