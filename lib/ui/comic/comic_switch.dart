import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

/// Square comic ON/OFF switch: ink border, sliding ink knob, yellow when on.
/// Exposes the same semantics as a platform switch (toggled + tap) and
/// keeps a 48 px tall tap target.
class ComicSwitch extends StatelessWidget {
  const ComicSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  static const width = 84.0;
  static const height = 40.0;
  static const _knob = 28.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    void toggle() => onChanged?.call(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: enabled,
      focusable: enabled,
      label: semanticLabel,
      onTap: enabled ? toggle : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? toggle : null,
        child: SizedBox(
          width: width,
          height: 48,
          child: Center(
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: value ? ComicColors.yellow : const Color(0xFFFFFFFF),
                border: Border.all(
                  color: ComicColors.ink,
                  width: ComicMetrics.border,
                ),
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: value
                        ? const Alignment(-0.55, 0)
                        : const Alignment(0.6, 0),
                    child: Text(
                      value ? 'ON' : 'OFF',
                      textScaler: TextScaler.noScaling,
                      style: ComicText.display(16),
                    ),
                  ),
                  Align(
                    alignment: value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        width: _knob,
                        height: _knob,
                        color: ComicColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
