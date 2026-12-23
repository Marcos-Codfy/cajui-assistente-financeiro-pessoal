import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O campo de pergunta da Juju como no app: o microfone dentro do campo e a
/// conversa por voz ao lado. Não há seta de enviar: a pergunta digitada vai
/// pela tecla "enviar" do teclado (07/12/2026). Enquanto a resposta chega, o
/// campo continua livre e o microfone dá lugar ao botão de parar.
class JujuComposer extends StatelessWidget {
  /// Cria o campo; com [answering], há uma resposta chegando.
  const new({this.answering = false, super.key});

  /// Se a Juju está respondendo agora.
  final bool answering;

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
            textInputAction: TextInputAction.send,
            trailing: CajuiIconButton(
              icon: answering ? CajuiIconData.stop : CajuiIconData.microphone,
              semanticLabel: answering
                  ? 'Parar a resposta'
                  : 'Ditar a pergunta',
              onPressed: _nothing,
            ),
          ),
        ),
        const SizedBox(width: CajuiSpacing.sm),
        CajuiIconButton(
          icon: CajuiIconData.voiceWave,
          semanticLabel: 'Conversar por voz',
          onPressed: answering ? null : _nothing,
        ),
      ],
    );
  }
}
