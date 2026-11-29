import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _changed(bool _) {}

/// O ajuste de sons dos Ajustes: a linha diz o que é, a chave diz se está
/// ligado.
class _SoundSetting extends StatefulWidget {
  const new();

  @override
  State<_SoundSetting> createState() => _SoundSettingState();
}

class _SoundSettingState extends State<_SoundSetting> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    return CajuiListRow(
      title: 'Sons do app',
      subtitle: _on ? 'Ligados' : 'Desligados',
      trailing: CajuiSwitch(
        value: _on,
        semanticLabel: 'Sons do app',
        onChanged: (value) => setState(() => _on = value),
      ),
    );
  }
}

DocSpecimen _state(String label, String api, {bool? value}) => (
  label: label,
  api: api,
  builder: (_) => CajuiSwitch(
    value: value ?? false,
    semanticLabel: 'Avisar gasto fora do padrão',
    onChanged: value == null ? null : _changed,
  ),
);

/// O interruptor: um ajuste que vale na hora, sem botão de salvar.
final ComponentDoc switchDoc = ComponentDoc(
  name: 'Interruptor',
  api: 'CajuiSwitch',
  summary:
      'A chave de liga e desliga de um ajuste: sons, avisos, gasto fora do '
      'padrão. Vale no toque, sem precisar salvar.',
  exampleWidth: 360,
  example: (_) => const _SoundSetting(),
  useWhen: const [
    'Para um ajuste de dois estados que passa a valer na hora.',
    'Na ponta de uma linha de lista (CajuiListRow), que diz o que a chave controla.',
  ],
  avoidWhen: const [
    'Para escolher entre opções que não são "sim ou não": use os chips (CajuiChip).',
    'Para uma ação que leva a algum lugar ou pede confirmação: use o botão (CajuiButton).',
    'Dentro de um formulário que só vale ao salvar: use o chip marcável (CajuiChip).',
  ],
  variants: [
    _state('Desligado', 'value: false', value: false),
    _state('Ligado', 'value: true', value: true),
  ],
  states: [
    _state('Habilitado', 'onChanged: alternar', value: true),
    _state('Desabilitado', 'onChanged: null'),
  ],
  props: const [
    (
      name: 'value',
      type: 'bool',
      byDefault: null,
      meaning: 'Se está ligado. Quem usa guarda o estado.',
    ),
    (
      name: 'onChanged',
      type: 'ValueChanged<bool>?',
      byDefault: null,
      meaning: 'Chamado com o novo valor ao tocar. Nulo desabilita a chave.',
    ),
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning:
          'Obrigatório: o que a chave controla, para o leitor de tela. '
          '"Sons do app", e não "Ligar".',
    ),
  ],
  code: '''
CajuiListRow(
  title: 'Sons do app',
  trailing: CajuiSwitch(
    value: settings.sounds,
    semanticLabel: 'Sons do app',
    onChanged: settings.setSounds,
  ),
)''',
  accessibility: const [
    'Ligado e desligado diferem pela posição do botão, e não só pela cor.',
    'O leitor de tela ouve o nome e o estado de alternância: ligado ou desligado.',
    'O botão tem contraste de pelo menos 3:1 contra o trilho nos dois estados.',
    'Com movimento reduzido, o botão troca de lado sem a mola.',
    'Quem usa precisa repetir no semanticLabel o mesmo nome da linha ao lado.',
  ],
  rules: const [
    (
      good: 'Nomeie o ajuste, e não a ação: "Sons do app".',
      bad: 'Um rótulo que muda com o estado: "Ligar sons" / "Desligar sons".',
    ),
    (
      good: 'Aplique o ajuste no toque, com o som de confirmação.',
      bad: 'Pôr um botão "Salvar" depois de uma tela de interruptores.',
    ),
  ],
);
