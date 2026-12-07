import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O campo de pergunta da Juju como no app: o microfone dentro do campo e a
/// conversa por voz ao lado. Não há seta de enviar: a pergunta digitada vai
/// pela tecla "enviar" do teclado (07/12/2026). Enquanto a resposta não
/// chega, tudo espera: uma pergunta por vez.
class JujuComposer extends StatelessWidget {
  /// Cria o campo; com [enabled] falso, ele espera a resposta.
  const new({this.enabled = true, super.key});

  /// Se dá para perguntar agora.
  final bool enabled;

  void _nothing() {}

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: CajuiTextField(
            label: 'Sua pergunta',
            hint: 'Quanto sobra neste mês?',
            enabled: enabled,
            textInputAction: TextInputAction.send,
            trailing: CajuiIconButton(
              icon: CajuiIconData.microphone,
              semanticLabel: 'Ditar a pergunta',
              onPressed: enabled ? _nothing : null,
            ),
          ),
        ),
        const SizedBox(width: CajuiSpacing.sm),
        CajuiIconButton(
          icon: CajuiIconData.voiceWave,
          semanticLabel: 'Conversar por voz',
          onPressed: enabled ? _nothing : null,
        ),
      ],
    );
  }
}
