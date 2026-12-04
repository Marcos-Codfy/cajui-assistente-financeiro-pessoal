import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// "O que foi lido" (RN-735): o que o app entendeu, o texto que o aparelho
/// extraiu e esse texto como sairia do aparelho, com os dados pessoais
/// trocados por marcadores.
///
/// Primeiro vem o que foi entendido — é a pergunta de quem abre a tela —, e
/// só depois o texto cru, que é longo e serve para conferir. O cupom é
/// inventado, CNPJ e CPF inclusive.
class ReadTextScreen extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  static const _unread = 'não consegui ler';

  /// O comprovante traduzido em campos; o que as regras não resolveram é
  /// dito assim, porque ficar em branco parece defeito.
  static final List<(String, String)> _understood = [
    ('Tipo do documento', 'Compra'),
    ('Valor', BrlFormatter.format(18640)),
    ('Data', '12 de outubro'),
    ('Estabelecimento', 'Mercado Boa Compra'),
    ('Forma de pagamento', _unread),
    ('Linhas de texto', '9'),
  ];

  static const _text =
      'MERCADO BOA COMPRA LTDA\n'
      'CNPJ 12.345.678/0001-90\n'
      'CUPOM FISCAL 004512\n'
      'ARROZ 5KG            32,90\n'
      'FEIJAO 1KG            9,80\n'
      'CAFE 500G            21,50\n'
      'OUTROS ITENS        122,20\n'
      'TOTAL R\$           186,40\n'
      '12/10/2026 18:42';

  static const _redacted =
      'MERCADO BOA COMPRA LTDA\n'
      'CNPJ [CNPJ]\n'
      'CUPOM FISCAL 004512\n'
      'ARROZ 5KG            32,90\n'
      'FEIJAO 1KG            9,80\n'
      'CAFE 500G            21,50\n'
      'OUTROS ITENS        122,20\n'
      'TOTAL R\$           186,40\n'
      '12/10/2026 18:42';

  @override
  Widget build(BuildContext context) {
    return MockScreen(
      back: true,
      title: 'O que foi lido',
      children: [
        const CajuiSectionTitle('O que eu entendi'),
        for (final (label, value) in _understood)
          CajuiListRow(title: label, trailing: _value(context, value)),
        const SizedBox(height: CajuiSpacing.xl),
        ..._section(
          context,
          'O texto do comprovante',
          'Como o aparelho leu, linha por linha. Fica só aqui: a imagem '
              'nunca é enviada.',
          _text,
        ),
        const SizedBox(height: CajuiSpacing.xl),
        ..._section(
          context,
          'Como sai do aparelho',
          'Só o texto, e com nome, CPF, conta e chave Pix mascarados.',
          _redacted,
        ),
      ],
    );
  }

  /// O valor de um campo. Apagado e em itálico quando não foi lido: a
  /// diferença entre "li isto" e "não li" é de forma, e não só de texto.
  static Widget _value(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    final unread = text == _unread;
    return Text(
      text,
      textAlign: TextAlign.end,
      style: theme.typography.body.copyWith(
        color: unread ? theme.colors.text.faint : theme.colors.text.primary,
        fontStyle: unread ? FontStyle.italic : FontStyle.normal,
      ),
    );
  }

  static List<Widget> _section(
    BuildContext context,
    String title,
    String explanation,
    String content,
  ) {
    final theme = CajuiTheme.of(context);
    return [
      CajuiSectionTitle(title),
      Text(
        explanation,
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
      const SizedBox(height: CajuiSpacing.md),
      CajuiCard(
        sunken: true,
        child: Text(content, style: theme.typography.caption),
      ),
    ];
  }
}
