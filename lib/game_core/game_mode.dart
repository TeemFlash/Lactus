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
  single(portals: false),

  /// The match in the Wizard Stadium, seven a side: one wide screen, played
  /// with the phone on its side, until the winged ball is caught.
  match(portals: false);

  const GameMode({this.roadLength = 12, this.portals = true});

  /// Islands from one portal to the next.
  final int roadLength;

  /// Whether roads end at portals.
  final bool portals;

  /// The dimensions it may be played in.
  List<WorldId> get worlds =>
      this == match ? const [WorldId.stadium] : WorldId.values;
}
