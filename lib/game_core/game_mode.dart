import 'worlds.dart';

/// How a round is played, whatever dimension it is in.
enum GameMode {
  /// From portal to portal for as long as the ball lasts.
  journey,

  /// Against the clock: every new island and every portal gives time back.
  sprint(roadLength: 8),

  /// Lava rises in every dimension.
  flood,

  /// Every portal deals the rules anew: the sky of one dimension over the
  /// rules of another.
  chaos(roadLength: 6),

  /// Once through every dimension on a short road each.
  tour(roadLength: 5),

  /// One dimension of the player's choice, without an end.
  single(portals: false);

  const GameMode({this.roadLength = 12, this.portals = true});

  /// Islands from one portal to the next.
  final int roadLength;

  /// Whether roads end at portals.
  final bool portals;

  /// The dimensions its portals may lead to. The match of the Wizard
  /// Stadium has rules and a length of its own, so only a journey has it.
  Iterable<WorldId> get worlds =>
      WorldId.values.where((world) => this == journey || !world.plays);
}
