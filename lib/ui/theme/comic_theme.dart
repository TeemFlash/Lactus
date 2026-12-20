import 'package:flutter/widgets.dart';

import '../../data/player_profile.dart';

abstract final class ComicColors {
  static const paper = Color(0xFFF4EBD6);
  static const ink = Color(0xFF111111);
  static const red = Color(0xFFE8322A);
  static const blue = Color(0xFF1F4FD8);
  static const yellow = Color(0xFFFFD83A);
  static const magenta = Color(0xFFFF3EA5);
  static const cyan = Color(0xFF22E6FF);
  static const night = Color(0xFF1B1F4A);
  static const ballOrange = Color(0xFFFF7A1A);
}

abstract final class ComicFonts {
  static const display = 'Bangers';
  static const marker = 'PermanentMarker';
  static const pixel = 'PressStart2P';
  static const body = 'Rubik';
}

abstract final class ComicText {
  static TextStyle display(double size, {Color color = ComicColors.ink}) =>
      TextStyle(fontFamily: ComicFonts.display, fontSize: size, color: color);

  static TextStyle marker(double size, {Color color = ComicColors.ink}) =>
      TextStyle(fontFamily: ComicFonts.marker, fontSize: size, color: color);

  static TextStyle pixel(double size, {Color color = ComicColors.ink}) =>
      TextStyle(fontFamily: ComicFonts.pixel, fontSize: size, color: color);

  static TextStyle label(
    double size, {
    Color color = ComicColors.ink,
    FontWeight weight = FontWeight.w800,
  }) => TextStyle(
    fontFamily: ComicFonts.body,
    fontSize: size,
    color: color,
    fontWeight: weight,
  );
}

abstract final class ComicMetrics {
  static const border = 4.0;
  static const shadow = Offset(6, 6);
}

/// True when decorative motion should be reduced: the player turned on
/// calm effects, or the system asks for fewer animations.
bool comicCalm(BuildContext context, PlayerProfile profile) =>
    profile.calmEffects || MediaQuery.disableAnimationsOf(context);
