import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _mark(CajuiCardSkin skin, {double size = 36}) =>
    CajuiBankMark(skin: skin, size: size, semanticLabel: skin.label);

/// Todas as marcas, percorrendo o enum: banco novo aparece aqui sozinho.
class _AllBanks extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Wrap(
      spacing: CajuiSpacing.lg,
      runSpacing: CajuiSpacing.lg,
      children: [
        for (final skin in CajuiCardSkin.values.where((skin) => skin.isBank))
          SizedBox(
            width: 76,
            child: Column(
              spacing: CajuiSpacing.xs,
              children: [
                CajuiBankMark(skin: skin, size: 44),
                Text(
                  skin.label,
                  textAlign: TextAlign.center,
                  style: theme.typography.caption,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A marca do banco: as iniciais na cor dele, ou o logo que o app fornecer.
final ComponentDoc bankMarkDoc = ComponentDoc(
  name: 'Marca do banco',
  api: 'CajuiBankMark',
  summary:
      'Uma plaquinha com as iniciais do banco, na cor dele. O pacote não traz '
      'nenhum logotipo, porque a marca pertence ao banco; se o app tiver uma '
      'imagem, ela entra no lugar das letras.',
  example: (_) => const _AllBanks(),
  useWhen: const [
    'Ao lado do nome de um cartão ou de uma conta, para reconhecer de relance.',
  ],
  avoidWhen: const [
    'Sozinha, sem o nome do cartão por perto.',
    'Para sugerir parceria com o banco: a marca só identifica o cartão que a pessoa cadastrou.',
  ],
  variants: [
    (
      label: 'Pequena',
      api: 'size: 24',
      builder: (_) => _mark(CajuiCardSkin.nubank, size: 24),
    ),
    (
      label: 'Padrão',
      api: 'size: 36',
      builder: (_) => _mark(CajuiCardSkin.nubank),
    ),
    (
      label: 'Grande',
      api: 'size: 56',
      builder: (_) => _mark(CajuiCardSkin.nubank, size: 56),
    ),
  ],
  states: [
    (
      label: 'Sem logo: as iniciais',
      api: 'logo: null',
      builder: (_) => _mark(CajuiCardSkin.itau, size: 44),
    ),
    (
      label: 'Cor que não é de banco: o ícone de cartão',
      api: 'skin: CajuiCardSkin.cajui',
      builder: (_) => _mark(CajuiCardSkin.cajui, size: 44),
    ),
  ],
  props: const [
    (
      name: 'skin',
      type: 'CajuiCardSkin',
      byDefault: null,
      meaning: 'O banco, pela cor escolhida para o cartão.',
    ),
    (
      name: 'logo',
      type: 'ImageProvider?',
      byDefault: 'null',
      meaning: 'A imagem que o app fornece. Se falhar, ficam as iniciais.',
    ),
    (
      name: 'size',
      type: 'double',
      byDefault: '36',
      meaning: 'O lado da plaquinha.',
    ),
    (
      name: 'semanticLabel',
      type: 'String?',
      byDefault: 'null',
      meaning: 'O nome do banco. Sem ele, a marca é enfeite.',
    ),
  ],
  code: '''
CajuiBankMark(
  skin: CajuiCardSkin.guess(card.name) ?? CajuiCardSkin.cajui,
  logo: logos[card.skin],
)''',
  accessibility: const [
    'As iniciais têm contraste conferido por teste sobre a plaquinha.',
    'Sem semanticLabel a marca fica calada, porque o nome costuma estar ao lado.',
  ],
  rules: const [
    (
      good: 'Deixe as iniciais quando não houver imagem com uso permitido.',
      bad: 'Copiar o logotipo do banco para dentro do pacote.',
    ),
  ],
);
