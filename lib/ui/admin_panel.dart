import 'package:material_ui/material_ui.dart';

import '../data/admin_gate.dart';
import '../data/mode_catalog.dart';
import '../data/player_profile.dart';
import '../game_core/game_tuning.dart';
import '../game_core/worlds.dart';
import 'menu_theme.dart';

/// The page behind the password in the settings: the password first, then
/// every number of the game and a way into every world.
class AdminPanel extends StatelessWidget {
  const AdminPanel({
    super.key,
    required this.profile,
    required this.gate,
    required this.look,
    required this.cardShape,
    this.onVisit,
  });

  final PlayerProfile profile;
  final AdminGate gate;
  final WorldMenuTheme look;
  final ShapeBorder cardShape;

  /// Starts a journey in a world, for the world tree in one of its realms.
  final void Function(WorldId world, Realm? realm)? onVisit;

  String _t(String ru, String en) => profile.language.text(ru, en);

  @override
  Widget build(BuildContext context) {
    if (!profile.adminOpen) {
      return _card([
        _PasswordForm(
          gate: gate,
          look: look,
          label: _t('Пароль', 'Password'),
          wrong: _t('Неверный пароль', 'Wrong password'),
          enter: _t('ОТКРЫТЬ', 'OPEN'),
          onOpen: () => profile.setAdminOpen(true),
        ),
      ]);
    }
    final tuning = profile.tuning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _note(
          _t(
            'Все мячи открыты. Острова меняются с новых рядов. Раунд с '
                'изменённой игрой не попадает в рекорды.',
            'All balls are open. Islands change from the next rows on. A '
                'round of a changed game sets no records.',
          ),
        ),
        const SizedBox(height: 16),
        _card([
          _switch(
            'immortal',
            _t('Мяч не погибает', 'The ball cannot be lost'),
            _t(
              'После падения и лавы он возвращается на остров',
              'After a fall or the lava it is put back on its island',
            ),
            tuning.immortal,
            (on) => profile.setTuning(tuning.copyWith(immortal: on)),
          ),
          _switch(
            'powers',
            _t('Способности мячей', 'Powers of the balls'),
            null,
            tuning.powers,
            (on) => profile.setTuning(tuning.copyWith(powers: on)),
          ),
          _switch(
            'balls-by-worlds',
            _t('Мячи открываются за миры', 'Balls open with worlds'),
            _t(
              'Для игры с закрытой панелью',
              'For the game with this panel closed',
            ),
            profile.ballsByWorlds,
            profile.setBallsByWorlds,
          ),
        ]),
        const SizedBox(height: 20),
        _card([
          for (final knob in TuningKnob.values)
            _KnobSlider(
              key: Key('knob-${knob.name}'),
              knob: knob,
              value: tuning[knob],
              look: look,
              name: _nameOf(knob),
              show: _show(knob),
              onSet: (value) =>
                  profile.setTuning(profile.tuning.withValue(knob, value)),
            ),
        ]),
        const SizedBox(height: 12),
        _button(
          'admin-reset',
          Icons.settings_backup_restore_rounded,
          _t('ВЕРНУТЬ КАК БЫЛО', 'BACK TO NORMAL'),
          tuning.plain ? null : () => profile.setTuning(const GameTuning()),
        ),
        const SizedBox(height: 24),
        _note(_t('Начать игру в мире', 'Start a round in a world')),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final world in WorldId.values)
              if (world != WorldId.asgard)
                _chip(
                  'visit-${world.name}',
                  worldCard(world).nameFor(profile.language),
                  () => onVisit?.call(world, null),
                ),
            for (final realm in Realm.values)
              _chip(
                'visit-${realm.name}',
                realmName(realm, profile.language),
                () => onVisit?.call(WorldId.asgard, realm),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _button(
          'admin-close',
          Icons.lock_rounded,
          _t('ЗАКРЫТЬ ПАНЕЛЬ НА ПАРОЛЬ', 'LOCK THE PANEL'),
          () => profile.setAdminOpen(false),
        ),
      ],
    );
  }

  String _nameOf(TuningKnob knob) => switch (knob) {
    TuningKnob.gravity => _t('Гравитация', 'Gravity'),
    TuningKnob.throwPower => _t('Сила броска', 'Throw power'),
    TuningKnob.speed => _t('Скорость игры', 'Game speed'),
    TuningKnob.islandSize => _t('Размер островов', 'Island size'),
    TuningKnob.gap => _t('Расстояние между рядами', 'Gap between rows'),
    TuningKnob.cracked => _t('Треснувшие острова', 'Cracked islands'),
    TuningKnob.crumble => _t(
      'Сколько держится остров',
      'How long islands hold',
    ),
    TuningKnob.lava => _t('Скорость лавы', 'Lava speed'),
    TuningKnob.wind => _t('Ветер', 'Wind'),
    TuningKnob.points => _t('Очки', 'Points'),
    TuningKnob.cooldown => _t('Перезарядка способностей', 'Power recharge'),
    TuningKnob.strayPortals => _t('Случайные порталы', 'Stray portals'),
    TuningKnob.sprintTime => _t('Время спринта', 'Sprint time'),
    TuningKnob.road => _t('Островов до портала', 'Islands to the portal'),
  };

  String Function(double) _show(TuningKnob knob) => (value) {
    if (knob == TuningKnob.road) {
      return value == 0 ? _t('обычно', 'normal') : '${value.round()}';
    }
    final digits = value.toStringAsFixed(2);
    return '×${digits.replaceFirst(RegExp(r'\.?0+$'), '')}';
  };

  Widget _card(List<Widget> children) => Material(
    color: look.card,
    shape: cardShape,
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _note(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(color: look.ink, fontSize: 14),
  );

  Widget _switch(
    String key,
    String label,
    String? line,
    bool value,
    ValueChanged<bool> onChanged,
  ) => SwitchListTile(
    key: Key('admin-$key'),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
    title: Text(
      label,
      style: TextStyle(
        color: look.ink,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    ),
    subtitle: line == null
        ? null
        : Text(line, style: TextStyle(color: look.ink, fontSize: 13)),
    activeThumbColor: look.switchThumb,
    activeTrackColor: look.switchTrack,
    inactiveThumbColor: Colors.white,
    inactiveTrackColor: look.switchOff,
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    value: value,
    onChanged: onChanged,
  );

  Widget _button(
    String key,
    IconData icon,
    String label,
    VoidCallback? onTap,
  ) => TextButton.icon(
    key: Key(key),
    onPressed: onTap,
    icon: Icon(icon),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: look.ink,
      minimumSize: const Size(48, 48),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _chip(String key, String label, VoidCallback onTap) => ActionChip(
    key: Key(key),
    label: Text(label),
    onPressed: onTap,
    backgroundColor: look.card,
    side: BorderSide(color: look.choiceBorder, width: 2),
    shape: const RoundedRectangleBorder(),
    labelStyle: TextStyle(
      color: look.ink,
      fontFamily: 'Roboto',
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({
    required this.gate,
    required this.look,
    required this.label,
    required this.wrong,
    required this.enter,
    required this.onOpen,
  });

  final AdminGate gate;
  final WorldMenuTheme look;
  final String label;
  final String wrong;
  final String enter;
  final VoidCallback onOpen;

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _text = TextEditingController();
  bool _wrong = false;

  void _try() {
    if (widget.gate.opens(_text.text.trim())) {
      FocusScope.of(context).unfocus();
      widget.onOpen();
    } else {
      _text.clear();
      setState(() => _wrong = true);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: color, width: 3),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('admin-password'),
            controller: _text,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _try(),
            style: TextStyle(color: look.ink, fontSize: 20),
            cursorColor: look.accent,
            decoration: InputDecoration(
              labelText: widget.label,
              labelStyle: TextStyle(color: look.ink),
              errorText: _wrong ? widget.wrong : null,
              enabledBorder: border(look.choiceBorder),
              focusedBorder: border(look.accent),
              errorBorder: border(const Color(0xFFC0392B)),
              focusedErrorBorder: border(const Color(0xFFC0392B)),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('admin-enter'),
            onPressed: _try,
            style: FilledButton.styleFrom(
              backgroundColor: look.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 52),
              shape: const RoundedRectangleBorder(),
              textStyle: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: Text(widget.enter),
          ),
        ],
      ),
    );
  }
}

/// One number of the game. It is set when the finger lets go of the slider.
class _KnobSlider extends StatefulWidget {
  const _KnobSlider({
    super.key,
    required this.knob,
    required this.value,
    required this.look,
    required this.name,
    required this.show,
    required this.onSet,
  });

  final TuningKnob knob;
  final double value;
  final WorldMenuTheme look;
  final String name;
  final String Function(double) show;
  final ValueChanged<double> onSet;

  @override
  State<_KnobSlider> createState() => _KnobSliderState();
}

class _KnobSliderState extends State<_KnobSlider> {
  double? _held;

  /// The slider's steps begin at the least value; this keeps 1 exactly 1.
  double _round(double value) => (value * 100).round() / 100;

  @override
  Widget build(BuildContext context) {
    final knob = widget.knob;
    final look = widget.look;
    final value = _held ?? widget.value;
    final style = TextStyle(
      color: look.ink,
      fontSize: 15,
      fontWeight: FontWeight.w800,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.name, style: style)),
              const SizedBox(width: 8),
              Text(
                widget.show(value),
                style: value == knob.normal
                    ? style
                    : style.copyWith(color: look.accent),
              ),
            ],
          ),
          Slider(
            value: value,
            min: knob.least,
            max: knob.most,
            divisions: knob.steps,
            activeColor: look.accent,
            inactiveColor: look.switchOff,
            semanticFormatterCallback: widget.show,
            onChanged: (value) => setState(() => _held = _round(value)),
            onChangeEnd: (value) {
              widget.onSet(_round(value));
              setState(() => _held = null);
            },
          ),
        ],
      ),
    );
  }
}
