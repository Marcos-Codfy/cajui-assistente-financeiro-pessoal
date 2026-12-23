import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/chat_bubble.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/assistant/juju_undo_row.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Uma resposta da Juju, como o app a monta: a fala e, embaixo, o que ela
/// fez com o "Desfazer" ao lado; ou, sem nada feito, o atalho para o número
/// na tela dele e o "Pode"/"Não" quando ela pede confirmação.
class JujuAnswer extends StatelessWidget {
  /// Cria a resposta [text].
  const new(
    this.text, {
    this.done,
    this.link,
    this.confirms = false,
    super.key,
  });

  /// O que ela disse.
  final String text;

  /// O que ela lançou, "Mercado · R$ 35,00"; com ele, a resposta ganha o
  /// "Desfazer", e não o atalho nem as respostas rápidas.
  final String? done;

  /// O atalho: "Ver no Meu mês" ou "Ver as dívidas". No app, só resposta
  /// com valor em reais aponta para algum lugar.
  final String? link;

  /// Se é a última resposta e pede um sim ou um não: só ela ganha "Pode" e
  /// "Não". "Qual das duas contas?" fica sem botão, porque nenhum dos dois
  /// responde.
  final bool confirms;

  @override
  Widget build(BuildContext context) {
    final done = this.done;
    final link = this.link;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChatBubble(text, speaker: JujuScreen.speaker),
        if (done != null) JujuUndoRow(done),
        if (done == null && link != null)
          Align(
            alignment: Alignment.centerLeft,
            child: CajuiButton(
              label: link,
              variant: CajuiButtonVariant.ghost,
              onPressed: DemoNav.to(context, DemoRoute.month),
            ),
          ),
        if (done == null && confirms) _quickReplies(),
      ],
    );
  }

  /// "Pode" e "Não": ela propõe, e a pessoa confirma com um toque.
  Widget _quickReplies() => Padding(
    padding: const EdgeInsets.only(top: CajuiSpacing.sm),
    child: Wrap(
      spacing: CajuiSpacing.sm,
      children: [
        for (final answer in const ['Pode', 'Não'])
          CajuiChip(label: answer, selected: false, onSelected: (_) {}),
      ],
    ),
  );
}
