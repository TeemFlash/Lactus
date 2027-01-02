import '../../game_core/worlds.dart';

/// The colours of a world of myth outside its sky and islands.
class MythLook {
  const MythLook({
    required this.ground,
    required this.dust,
    required this.ink,
    required this.bar,
    required this.ride,
    this.falling = false,
  });

  /// The starting hill, lightest first, as `groundFill` takes it.
  final List<int> ground;

  /// What a landing throws up.
  final (int, int) dust;

  /// The shadow of the score.
  final int ink;

  /// The system bar under the game.
  final int bar;

  /// The tiles that close over the screen on the way there.
  final List<int> ride;

  /// Whether those tiles fall from the top; otherwise they rise.
  final bool falling;
}

/// Null for the older worlds, which have their own.
MythLook? mythLook(WorldId world) => switch (world) {
  WorldId.olympus => const MythLook(
    ground: [
      0xFFFFF2C8,
      0xFFF6DDA0,
      0xFFDDBB80,
      0xFFB79A72,
      0xFF8E7E6C,
      0xFF6A6664,
    ],
    dust: (0xFFFFF2C8, 0xFFDDBB80),
    ink: 0xFF33302E,
    bar: 0xFFA08C68,
    ride: [0xFFFFFFFF, 0xFFF4E8D0, 0xFFF2C64A, 0xFF92C4EE, 0xFF4488D8],
    falling: true,
  ),
  WorldId.asgard => const MythLook(
    ground: [
      0xFFB4D468,
      0xFF86B044,
      0xFF5F8C36,
      0xFF565058,
      0xFF443F47,
      0xFF35313A,
    ],
    dust: (0xFFB4D468, 0xFF76829F),
    ink: 0xFF1C2836,
    bar: 0xFF2A3A4C,
    ride: [0xFFFF7A7A, 0xFFFFE57A, 0xFF8EEB9A, 0xFF72DCF2, 0xFFC98CF4],
    falling: true,
  ),
  WorldId.atlantis => const MythLook(
    ground: [
      0xFFFFF3CC,
      0xFFDBC088,
      0xFFA8A488,
      0xFF6E8C88,
      0xFF467480,
      0xFF2C5A70,
    ],
    dust: (0xFFF2DDA4, 0xFFCFFFF6),
    ink: 0xFF0E3256,
    bar: 0xFF0D2634,
    ride: [0xFFE8FFFA, 0xFF66DCE0, 0xFF269ABE, 0xFF175E8C, 0xFF0E3256],
  ),
  WorldId.underworld => const MythLook(
    ground: [
      0xFFBCB0CC,
      0xFF766A90,
      0xFF584E70,
      0xFF423A58,
      0xFF302A44,
      0xFF221D32,
    ],
    dust: (0xFFBCB0CC, 0xFF56E0C8),
    ink: 0xFF1A1334,
    bar: 0xFF0D0918,
    ride: [0xFF0C0818, 0xFF231B46, 0xFF3E3460, 0xFF246874, 0xFF56E0C8],
  ),
  WorldId.sands => const MythLook(
    ground: [
      0xFFFFF2C2,
      0xFFF0C56E,
      0xFFDCA652,
      0xFFC08C4C,
      0xFFA47244,
      0xFF885A3C,
    ],
    dust: (0xFFFBDF96, 0xFFDCA652),
    ink: 0xFF1E3A44,
    bar: 0xFF1C424C,
    ride: [0xFFFFE8A0, 0xFFF0C56E, 0xFFDCA652, 0xFFB6824E, 0xFF7E5438],
  ),
  WorldId.tengri => const MythLook(
    ground: [
      0xFFF4F0A0,
      0xFFB0C250,
      0xFF88A040,
      0xFF7C7C40,
      0xFF8C5E40,
      0xFF6C4834,
    ],
    dust: (0xFFB0C250, 0xFFA4724C),
    ink: 0xFF0A4C84,
    bar: 0xFF3C5434,
    ride: [0xFF00AFCA, 0xFF1E9CD6, 0xFFFFD84A, 0xFFFFF0C0, 0xFF0A6CB4],
    falling: true,
  ),
  WorldId.spirits => const MythLook(
    ground: [
      0xFFFFC8DC,
      0xFF74B474,
      0xFF4F9064,
      0xFF4C6C64,
      0xFF4E4C62,
      0xFF3E354C,
    ],
    dust: (0xFFFFA8C8, 0xFF74B474),
    ink: 0xFF3A1A50,
    bar: 0xFF1A1426,
    ride: [0xFFFFE4EE, 0xFFFFB0CC, 0xFFEC7CA8, 0xFF823E88, 0xFF22184E],
    falling: true,
  ),
  WorldId.sun => const MythLook(
    ground: [
      0xFFC8F07C,
      0xFF5CB44A,
      0xFF3E9042,
      0xFF4C6E44,
      0xFF72605A,
      0xFF5A4A4A,
    ],
    dust: (0xFF90D85C, 0xFFA6927A),
    ink: 0xFF0F4A4E,
    bar: 0xFF1C4440,
    ride: [0xFFFFE066, 0xFFF4AC30, 0xFFC8A47C, 0xFF3E9042, 0xFF18687E],
  ),
  WorldId.road => const MythLook(
    ground: [
      0xFFD8F27C,
      0xFFA6CF62,
      0xFF75AC49,
      0xFF5C893A,
      0xFF5D6837,
      0xFF5E4634,
    ],
    dust: (0xFF7CC044, 0xFFA87850),
    ink: 0xFF1E3A1A,
    bar: 0xFF2E4A22,
    ride: [0xFFFFE27A, 0xFFA8D860, 0xFF5C9A3C, 0xFF7E5434, 0xFFF0B83C],
  ),
  WorldId.corsairs => const MythLook(
    ground: [
      0xFFFFF4D0,
      0xFFE9D9B2,
      0xFFD3BE93,
      0xFFB0A281,
      0xFF7F867A,
      0xFF4E6A74,
    ],
    dust: (0xFFF0E0B0, 0xFFC8B084),
    ink: 0xFF0A2438,
    bar: 0xFF0C2430,
    ride: [0xFF8CE8D0, 0xFF2E8C98, 0xFF1A5070, 0xFF12304C, 0xFFF0C048],
  ),
  WorldId.winter => const MythLook(
    ground: [
      0xFFFFFFFF,
      0xFFE7EEF9,
      0xFFD0DDF3,
      0xFFAFBFDE,
      0xFF8696BB,
      0xFF5C6C98,
    ],
    dust: (0xFFFFFFFF, 0xFFB8CCEC),
    ink: 0xFF24386A,
    bar: 0xFF3A4C78,
    ride: [0xFFFFFFFF, 0xFFCFE4FA, 0xFF8CB4E4, 0xFF4C70B0, 0xFFFFD880],
    falling: true,
  ),
  WorldId.jungle => const MythLook(
    ground: [
      0xFFB8F06C,
      0xFF87C859,
      0xFF56A046,
      0xFF447C38,
      0xFF515B31,
      0xFF5E3A2A,
    ],
    dust: (0xFF6CC848, 0xFF8A5A38),
    ink: 0xFF0E2E1C,
    bar: 0xFF16301A,
    ride: [0xFF5CF08A, 0xFF2E8C44, 0xFF14502C, 0xFFE8DCB8, 0xFF8A5230],
  ),
  WorldId.lamp => const MythLook(
    ground: [
      0xFFFFE4C0,
      0xFFEFC7A2,
      0xFFE0AA83,
      0xFFC2896D,
      0xFF96645E,
      0xFF6A3E50,
    ],
    dust: (0xFFFFDCA8, 0xFFC88A68),
    ink: 0xFF22123E,
    bar: 0xFF3A2038,
    ride: [0xFFFFD84A, 0xFFF07A9C, 0xFF8A4AA0, 0xFF3C2468, 0xFF5CD8D0],
    falling: true,
  ),
  WorldId.fitness => const MythLook(
    ground: [
      0xFFB48CF0,
      0xFF8C60D8,
      0xFF7048BC,
      0xFF5A3A9C,
      0xFF48307C,
      0xFF342260,
    ],
    dust: (0xFFFFDC4C, 0xFFFF6AA8),
    ink: 0xFF34185C,
    bar: 0xFF3A1E68,
    ride: [0xFFFFDC4C, 0xFFFF6AA8, 0xFF3CD4C8, 0xFF4C8CF4, 0xFF7038B0],
    falling: true,
  ),
  _ => null,
};
