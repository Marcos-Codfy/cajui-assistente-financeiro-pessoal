import 'package:domain/domain.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// As cores de cartão que o app sabe desenhar.
///
/// O desenho mora no design system, que o servidor não enxerga. Aqui fica só
/// o identificador de cada cor, que é o que viaja no cartão; cor que o app
/// não conhece ele desenha com a de sempre.
abstract final class CardSkins {
  static const _names = {
    'cajui': 'Cajuí',
    'pequi': 'Pequi',
    'ipe-amarelo': 'Ipê-amarelo',
    'ipe-roxo': 'Ipê-roxo',
    'buriti': 'Buriti',
    'folha': 'Folha do cerrado',
    'barro': 'Barro',
    'ceu': 'Céu',
    'grafite': 'Grafite',
    'nubank': 'Nubank',
    'neon': 'Neon',
    'itau': 'Itaú',
    'mercadopago': 'Mercado Pago',
    'inter': 'Inter',
    'c6': 'C6',
    'picpay': 'PicPay',
    'santander': 'Santander',
    'bradesco': 'Bradesco',
    'bb': 'Banco do Brasil',
    'caixa': 'Caixa',
    'will': 'Will',
    'pagbank': 'PagBank',
    'next': 'Next',
    'btg': 'BTG',
    'xp': 'XP',
    'sicoob': 'Sicoob',
    'sicredi': 'Sicredi',
    'digio': 'Digio',
  };

  /// A cor pelo nome comum, para "deixa ele roxo".
  static const _colors = {
    'laranja': 'cajui',
    'ambar': 'pequi',
    'amarelo': 'ipe-amarelo',
    'roxo': 'ipe-roxo',
    'rosa': 'ipe-roxo',
    'vinho': 'buriti',
    'verde': 'folha',
    'vermelho': 'barro',
    'marrom': 'barro',
    'azul': 'ceu',
    'cinza': 'grafite',
    'preto': 'grafite',
  };

  /// Os identificadores, para a descrição da ferramenta.
  static final String options = _names.keys.join(', ');

  /// O identificador da cor [said], pelo id, pelo nome ou pela cor comum.
  static String parse(String said) {
    final id = said.trim().toLowerCase();
    if (_names.containsKey(id)) return id;
    final plain = PossibleDuplicate.normalize(said);
    for (final MapEntry(key: slug, value: name) in _names.entries) {
      if (PossibleDuplicate.normalize(name) == plain) return slug;
    }
    return _colors[plain] ??
        (throw ToolRefusal('cor desconhecida: "$said"; use uma de: $options'));
  }

  /// O nome da cor [slug] para a pessoa ler.
  static String nameOf(String slug) => _names[slug] ?? slug;
}
