import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/shell/gallery_section.dart';

/// O que o celular vibra em cada acontecimento. O botão "Sentir" só faz
/// efeito num celular que vibra: no computador, a tabela é o que há para ver.
class HapticTable extends StatelessWidget {
  /// Cria a seção.
  const new({super.key});

  static final List<(String, String, void Function(CajuiFeedback))> _rows = [
    (
      'Vez da voz · só vibração',
      'Na conversa por voz, avisa que a Juju ouviu ou vai falar. Sem som, '
          'para não competir com a fala nem entrar no microfone.',
      (feedback) => feedback.voiceTurn(),
    ),
    (
      'Passo do contador · só vibração',
      'O tique mais leve do sistema: segurando o botão, são vários por '
          'segundo.',
      (feedback) => feedback.stepped(),
    ),
    (
      'Salvo · pulso médio, com som',
      'Conta paga, cadastro guardado, proposta confirmada.',
      (feedback) => feedback.saved(),
    ),
    (
      'Desfeito · pulso leve, com som',
      'Desfazer responde tão leve quanto lançar.',
      (feedback) => feedback.undone(),
    ),
  ];

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Vibração',
    description:
        'A vibração tem a sua própria chave nos Ajustes do app e funciona com '
        'o som desligado.',
    child: Column(
      children: [
        for (final (title, detail, feel) in _rows)
          CajuiListRow(
            leading: const CajuiIcon(CajuiIconData.vibrate, size: 20),
            title: title,
            subtitle: detail,
            trailing: _button(context, feel),
          ),
      ],
    ),
  );

  /// O botão não responde com o toque dele: só se sente o da linha.
  static Widget _button(
    BuildContext context,
    void Function(CajuiFeedback) feel,
  ) {
    final feedback = CajuiFeedbackScope.of(context);
    return CajuiFeedbackScope(
      feedback: const SilentFeedback(),
      child: CajuiButton(
        label: 'Sentir',
        size: CajuiButtonSize.compact,
        variant: CajuiButtonVariant.secondary,
        onPressed: () => feel(feedback),
      ),
    );
  }
}
