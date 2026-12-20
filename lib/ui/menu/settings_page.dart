import 'package:material_ui/material_ui.dart';

import '../../data/player_profile.dart';
import '../comic/comic_panel.dart';
import '../comic/comic_switch.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

/// Settings: sound, vibration and calm effects as comic panels with ON/OFF
/// switches, then photo credits and the version tag.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.profile,
    required this.onBack,
    required this.minHeight,
  });

  final PlayerProfile profile;
  final VoidCallback onBack;
  final double minHeight;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ComicHeader(title: 'SETTINGS', onBack: onBack),
            const SizedBox(height: 34),
            _SettingRow(
              switchKey: 'sound-switch',
              title: 'SOUND',
              semanticLabel: 'Sound',
              icon: Icons.volume_up_rounded,
              rotation: -1,
              value: profile.soundEnabled,
              onChanged: (v) =>
                  saveProfileChange(context, () => profile.setSoundEnabled(v)),
            ),
            const SizedBox(height: 18),
            _SettingRow(
              switchKey: 'vibration-switch',
              title: 'VIBRATION',
              semanticLabel: 'Vibration',
              icon: Icons.vibration_rounded,
              rotation: 1,
              value: profile.vibrationEnabled,
              onChanged: (v) => saveProfileChange(
                context,
                () => profile.setVibrationEnabled(v),
              ),
            ),
            const SizedBox(height: 18),
            _SettingRow(
              switchKey: 'calm-switch',
              title: 'CALM EFFECTS',
              subtitle: 'Softer glitch and no screen flashes',
              note: MediaQuery.disableAnimationsOf(context)
                  ? 'On because your phone reduces motion'
                  : null,
              semanticLabel: 'Calm effects',
              icon: Icons.bolt_rounded,
              rotation: -0.5,
              value: profile.calmEffects,
              onChanged: (v) =>
                  saveProfileChange(context, () => profile.setCalmEffects(v)),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              MarkerLink(
                key: const Key('photo-credits'),
                label: 'Photo credits',
                onTap: () => showPhotoCredits(context),
              ),
              Transform.rotate(
                angle: -0.05,
                child: Text(
                  'LACTUS v2.0',
                  style: ComicText.display(
                    18,
                    color: const Color(0xFF3A3A3A),
                  ).copyWith(letterSpacing: 1),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.switchKey,
    required this.title,
    required this.semanticLabel,
    required this.icon,
    required this.rotation,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.note,
  });

  final String switchKey;
  final String title;
  final String? subtitle;

  /// Extra line, e.g. why calm effects are forced on by the system.
  final String? note;
  final String semanticLabel;
  final IconData icon;
  final double rotation;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    // The whole row toggles; the switch itself carries the semantics.
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: () => onChanged(!value),
    child: ComicPanel(
      color: const Color(0xFFFFFFFF),
      rotation: rotation,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: ComicColors.ink, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: ComicText.display(26).copyWith(letterSpacing: 1),
                    ),
                  ),
                ),
                if (subtitle case final text?)
                  Text(
                    text,
                    style: ComicText.label(
                      12,
                      color: const Color(0xFF3A3A3A),
                      weight: FontWeight.w500,
                    ).copyWith(height: 1.3),
                  ),
                if (note case final text?)
                  Text(
                    text,
                    key: Key('$switchKey-note'),
                    style: ComicText.label(
                      12,
                      color: ComicColors.blue,
                    ).copyWith(height: 1.3),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ComicSwitch(
            key: Key(switchKey),
            value: value,
            semanticLabel: semanticLabel,
            onChanged: onChanged,
          ),
        ],
      ),
    ),
  );
}
