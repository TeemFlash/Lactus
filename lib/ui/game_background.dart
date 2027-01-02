import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/customization_catalog.dart';
import '../data/player_profile.dart';

class GameBackground extends StatelessWidget {
  const GameBackground({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final style = backgroundStyles.firstWhere(
      (style) => style.id == profile.selectedBackground,
      orElse: () => backgroundStyles.first,
    );
    final night = style.id == 'night';
    Widget? photo;
    if (profile.selectedBackground == 'photo' && profile.photoPath != null) {
      photo = Image.file(
        File(profile.photoPath!),
        key: const Key('custom-photo-background'),
        fit: BoxFit.cover,
        cacheWidth: 1080,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      );
    } else if (style.asset != null && style.id != 'islands') {
      photo = Image.asset(style.asset!, fit: BoxFit.cover, cacheWidth: 1080);
    }
    return IgnorePointer(
      child: ColoredBox(
        color: Color(style.color),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?photo,
            if (photo != null)
              ColoredBox(
                color: night
                    ? const Color(0xCC172230)
                    : const Color(0xA6E8E8E8),
              ),
          ],
        ),
      ),
    );
  }
}
