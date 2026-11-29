import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/doc_rules.dart';
import 'package:gallery/src/shell/gallery_page.dart';
import 'package:gallery/src/shell/gallery_section.dart';
import 'package:gallery/src/shell/gallery_specimen.dart';
import 'package:gallery/src/shell/gallery_specimens.dart';

/// O padrão das mensagens de erro: todo erro vem do catálogo, diz o que
/// aconteceu, o que ficou guardado e o que dá para fazer, e tem pelo menos
/// uma saída.
class ErrorsPatternPage extends StatelessWidget {
  /// Cria a página.
  const new({super.key});

  static void _nothing() {}

  static const _anatomy = [
    (
      'O que aconteceu',
      'Específico, sem culpar a pessoa: "O servidor não respondeu a tempo", '
          'nunca "Algo deu errado".',
    ),
    (
      'O que ficou guardado',
      'Se a falha interrompeu algo, o texto diz o que está a salvo: o '
          'comprovante, o lançamento na fila, os dados no servidor.',
    ),
    (
      'O que dá para fazer',
      'Toda mensagem tem ao menos uma saída, num botão dentro do aviso, '
          'perto da explicação.',
    ),
    (
      'O código, quando ajuda',
      'Em captura, sincronização, dados, servidor e falha do app, o código '
          'aparece discreto embaixo ("Código E-CAPT-01"), para achar o motivo.',
    ),
  ];

  @override
  Widget build(BuildContext context) => GalleryPage(
    title: 'Mensagens de erro',
    lead:
        'Todo erro que o Cajui mostra está num catálogo, com código, texto e '
        'saída, e a tela não escreve erro à mão. Não existe erro genérico: '
        'falha sem linha no catálogo ganha uma antes de aparecer.',
    sections: [_parts(context), _examples, _rules],
  );

  static Widget _parts(BuildContext context) => GallerySection(
    title: 'As quatro partes',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CajuiSpacing.md,
      children: [
        for (final (title, text) in _anatomy) _part(context, title, text),
      ],
    ),
  );

  static const Widget _examples = GallerySection(
    title: 'Exemplos do catálogo',
    description:
        'O aviso fica na tela até ser resolvido: nada de balão que some '
        'sozinho. O tom é o da conversa, sem exclamação e sem alarme.',
    child: GallerySpecimens(
      children: [
        GallerySpecimen(
          state: 'E-NET-02 · sem resposta',
          width: 380,
          child: CajuiNotice(
            what:
                'O servidor não respondeu a tempo. O lançamento ficou na '
                'fila e sobe sozinho.',
            primaryAction: CajuiNoticeAction(
              label: 'Tentar de novo',
              onPressed: _nothing,
            ),
          ),
        ),
        GallerySpecimen(
          state: 'E-STORAGE-01 · sem espaço',
          width: 380,
          child: CajuiNotice(
            what:
                'O aparelho está sem espaço, e não deu para guardar os '
                'lançamentos novos. O que já estava salvo continua salvo.',
            primaryAction: CajuiNoticeAction(
              label: 'Abrir armazenamento',
              onPressed: _nothing,
            ),
            secondaryAction: CajuiNoticeAction(
              label: 'Tentar de novo',
              onPressed: _nothing,
            ),
          ),
        ),
      ],
    ),
  );

  static const Widget _rules = GallerySection(
    title: 'Faça e evite',
    child: DocRules(
      rules: [
        (
          good: 'Diga o que ficou guardado: "O comprovante está guardado."',
          bad: 'Só "Erro ao processar." — a pessoa não sabe se perdeu o que fez.',
        ),
        (
          good: 'Dê a saída dentro do aviso: "Tentar de novo", "Digitar o valor".',
          bad: 'Explicar o problema e deixar a pessoa procurar sozinha o que fazer.',
        ),
      ],
    ),
  );

  static Widget _part(BuildContext context, String title, String text) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CajuiSpacing.xs,
      children: [
        Text(
          title,
          style: theme.typography.bodyStrong.copyWith(
            color: theme.colors.text.primary,
          ),
        ),
        Text(
          text,
          style: theme.typography.body.copyWith(color: theme.colors.text.muted),
        ),
      ],
    );
  }
}
