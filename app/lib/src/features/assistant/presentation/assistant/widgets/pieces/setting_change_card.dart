import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/juju_settings.dart';
import 'package:cajui/src/features/assistant/application/setting_change.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/setting_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ajuste que a Juju mudou, com o controle vivo e o Desfazer (RN-1206).
/// Mudou de ideia, a pessoa toca aqui mesmo, sem ir a Ajustes.
class SettingChangeCard extends ConsumerStatefulWidget {
  /// Cria o cartão de [change].
  const new(this.change, {super.key});

  /// O que mudou.
  final SettingChange change;

  @override
  ConsumerState<SettingChangeCard> createState() => _SettingChangeCardState();
}

class _SettingChangeCardState extends ConsumerState<SettingChangeCard> {
  late String _value = ref
      .read(jujuSettingsProvider)
      .valueOf(widget.change.setting);

  bool get _isSwitch => widget.change.setting.options.contains(AppSetting.on);

  void _set(String value) {
    ref.read(jujuSettingsProvider).change(widget.change.setting, value);
    setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CajuiSpacing.sm,
        children: [
          Row(
            spacing: CajuiSpacing.md,
            children: [
              Expanded(child: _texts(theme)),
              if (_isSwitch) _switch() else ?_undo(),
            ],
          ),
          if (!_isSwitch) _options(),
          if (_isSwitch) CajuiUnfold(child: _undo()),
        ],
      ),
    );
  }

  Widget _texts(CajuiThemeData theme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        SettingWords.title(widget.change.setting),
        style: theme.typography.bodyStrong,
      ),
      Text(
        SettingWords.about(_value),
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    ],
  );

  Widget _switch() => CajuiSwitch(
    value: _value == AppSetting.on,
    semanticLabel: SettingWords.title(widget.change.setting),
    onChanged: (on) => _set(on ? AppSetting.on : AppSetting.off),
  );

  Widget _options() => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final option in widget.change.setting.options)
        CajuiChip(
          label: SettingWords.value(option),
          selected: option == _value,
          exclusive: true,
          onSelected: (_) => _set(option),
        ),
    ],
  );

  /// O Desfazer só aparece quando há o que desfazer.
  Widget? _undo() {
    final before = widget.change.before;
    if (before == _value) return null;
    return Align(
      alignment: Alignment.centerRight,
      widthFactor: 1,
      child: CajuiButton(
        label: 'Desfazer',
        variant: CajuiButtonVariant.ghost,
        size: CajuiButtonSize.compact,
        silent: true,
        onPressed: () {
          CajuiFeedbackScope.of(context).undone();
          _set(before);
        },
      ),
    );
  }
}
