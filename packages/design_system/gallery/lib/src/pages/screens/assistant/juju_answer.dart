import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/chat_bubble.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Uma resposta da Juju, como o app a monta: a fala e, embaixo, o que ela
/// fez com o "Desfazer" ao lado; ou, sem nada feito, o atalho para o número
/// na tela dele e o "Pode"/"Não" quando ela termina perguntando.
class JujuAnswer extends StatefulWidget {
  /// Cria a resposta [text].
  const new(this.text, {this.done, this.link, this.last = false, super.key});

  /// O que ela disse.
  final String text;

  /// O que ela lançou, "Mercado · R$ 35,00"; com ele, a resposta ganha o
  /// "Desfazer", e não o atalho nem as respostas rápidas.
  final String? done;

  /// O atalho: "Ver no Meu mês" ou "Ver as dívidas". No app, só resposta
  /// com valor em reais aponta para algum lugar.
  final String? link;

  /// Se é a última resposta: só ela ganha "Pode" e "Não", para pergunta
  /// velha não ganhar botão.
  final bool last;

  @override
  State<JujuAnswer> createState() => _JujuAnswerState();
}

class _JujuAnswerState extends State<JujuAnswer> {
  /// Desfeito, o botão vira "Desfeito" e apaga: a linha fica como registro
  /// do que aconteceu.
  bool _undone = false;

  @override
  Widget build(BuildContext context) {
    final done = widget.done;
    final link = widget.link;
    final asks = widget.last && widget.text.trimRight().endsWith('?');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChatBubble(widget.text, speaker: JujuScreen.speaker),
        if (done != null) _undoRow(context, done),
        if (done == null && link != null)
          Align(
            alignment: Alignment.centerLeft,
            child: CajuiButton(
              label: link,
              variant: CajuiButtonVariant.ghost,
              onPressed: DemoNav.to(context, DemoRoute.month),
            ),
          ),
        if (done == null && asks) _quickReplies(),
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

  Widget _undoRow(BuildContext context, String done) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              done,
              style: theme.typography.caption.copyWith(
                color: theme.colors.text.muted,
              ),
            ),
          ),
          CajuiButton(
            label: _undone ? 'Desfeito' : 'Desfazer',
            variant: CajuiButtonVariant.ghost,
            size: CajuiButtonSize.compact,
            onPressed: _undone ? null : () => setState(() => _undone = true),
          ),
        ],
      ),
    );
  }
}
