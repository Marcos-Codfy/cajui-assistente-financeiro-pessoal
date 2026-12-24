import 'dart:ui' show Color;

import 'package:design_system/src/components/credit_card/card_skin_names.dart';
import 'package:design_system/src/tokens/primitives/cajui_bank_palette.dart';
import 'package:design_system/src/tokens/primitives/cajui_cerrado_palette.dart';

/// A cor do plástico do cartão; o app guarda só o [slug]. As de banco são só
/// referência, para reconhecer o cartão de relance: nomes e marcas pertencem
/// aos seus donos, e o pacote traz as iniciais ([monogram]), nunca o logotipo.
enum CajuiCardSkin {
  /// O laranja do Cajui, o tom de ação do tema.
  cajui('cajui', 'Cajuí', null, null),

  /// O âmbar do pequi.
  pequi(
    'pequi',
    'Pequi',
    CajuiCerradoPalette.pequiTop,
    CajuiCerradoPalette.pequiBottom,
  ),

  /// O mostarda do ipê-amarelo.
  ipeAmarelo(
    'ipe-amarelo',
    'Ipê-amarelo',
    CajuiCerradoPalette.ipeAmareloTop,
    CajuiCerradoPalette.ipeAmareloBottom,
  ),

  /// O rosa-arroxeado do ipê-roxo.
  ipeRoxo(
    'ipe-roxo',
    'Ipê-roxo',
    CajuiCerradoPalette.ipeRoxoTop,
    CajuiCerradoPalette.ipeRoxoBottom,
  ),

  /// O vinho do buriti.
  buriti(
    'buriti',
    'Buriti',
    CajuiCerradoPalette.buritiTop,
    CajuiCerradoPalette.buritiBottom,
  ),

  /// O verde-oliva da folha seca.
  folha(
    'folha',
    'Folha do cerrado',
    CajuiCerradoPalette.folhaTop,
    CajuiCerradoPalette.folhaBottom,
  ),

  /// O vermelho da terra.
  barro(
    'barro',
    'Barro',
    CajuiCerradoPalette.barroTop,
    CajuiCerradoPalette.barroBottom,
  ),

  /// O azul do céu de seca.
  ceu(
    'ceu',
    'Céu de seca',
    CajuiCerradoPalette.ceuTop,
    CajuiCerradoPalette.ceuBottom,
  ),

  /// O cinza-chumbo, para quem não quer cor.
  grafite(
    'grafite',
    'Grafite',
    CajuiCerradoPalette.grafiteTop,
    CajuiCerradoPalette.grafiteBottom,
  ),

  /// Roxo, referência do cartão Nubank.
  nubank(
    'nubank',
    'Nubank',
    CajuiBankPalette.nubankTop,
    CajuiBankPalette.nubankBottom,
    monogram: 'nu',
  ),

  /// Azul-claro, referência do cartão Neon.
  neon(
    'neon',
    'Neon',
    CajuiBankPalette.neonTop,
    CajuiBankPalette.neonBottom,
    monogram: 'ne',
    darkInk: true,
  ),

  /// Laranja, referência do cartão Itaú.
  itau(
    'itau',
    'Itaú',
    CajuiBankPalette.itauTop,
    CajuiBankPalette.itauBottom,
    monogram: 'it',
    darkInk: true,
  ),

  /// Azul, referência do cartão Mercado Pago.
  mercadoPago(
    'mercadopago',
    'Mercado Pago',
    CajuiBankPalette.mercadoPagoTop,
    CajuiBankPalette.mercadoPagoBottom,
    monogram: 'mp',
  ),

  /// Laranja mais claro, referência do cartão Inter.
  inter(
    'inter',
    'Inter',
    CajuiBankPalette.interTop,
    CajuiBankPalette.interBottom,
    monogram: 'in',
    darkInk: true,
  ),

  /// Grafite quase preto, referência do cartão C6 Bank.
  c6(
    'c6',
    'C6 Bank',
    CajuiBankPalette.c6Top,
    CajuiBankPalette.c6Bottom,
    monogram: 'c6',
  ),

  /// Verde, referência do cartão PicPay.
  picpay(
    'picpay',
    'PicPay',
    CajuiBankPalette.picpayTop,
    CajuiBankPalette.picpayBottom,
    monogram: 'pp',
  ),

  /// Vermelho, referência do cartão Santander.
  santander(
    'santander',
    'Santander',
    CajuiBankPalette.santanderTop,
    CajuiBankPalette.santanderBottom,
    monogram: 'sa',
  ),

  /// Vermelho-vinho, referência do cartão Bradesco.
  bradesco(
    'bradesco',
    'Bradesco',
    CajuiBankPalette.bradescoTop,
    CajuiBankPalette.bradescoBottom,
    monogram: 'br',
  ),

  /// Amarelo, referência do cartão Banco do Brasil.
  bancoDoBrasil(
    'bb',
    'Banco do Brasil',
    CajuiBankPalette.bancoDoBrasilTop,
    CajuiBankPalette.bancoDoBrasilBottom,
    monogram: 'bb',
    darkInk: true,
  ),

  /// Azul fechado, referência do cartão Caixa.
  caixa(
    'caixa',
    'Caixa',
    CajuiBankPalette.caixaTop,
    CajuiBankPalette.caixaBottom,
    monogram: 'cx',
  ),

  /// Amarelo-ouro, referência do cartão Will Bank.
  willBank(
    'will',
    'Will Bank',
    CajuiBankPalette.willBankTop,
    CajuiBankPalette.willBankBottom,
    monogram: 'wi',
    darkInk: true,
  ),

  /// Verde-limão, referência do cartão PagBank.
  pagbank(
    'pagbank',
    'PagBank',
    CajuiBankPalette.pagbankTop,
    CajuiBankPalette.pagbankBottom,
    monogram: 'pb',
    darkInk: true,
  ),

  /// Verde vivo, referência do cartão Next.
  next(
    'next',
    'Next',
    CajuiBankPalette.nextTop,
    CajuiBankPalette.nextBottom,
    monogram: 'nx',
    darkInk: true,
  ),

  /// Azul-marinho, referência do cartão BTG Pactual.
  btg(
    'btg',
    'BTG Pactual',
    CajuiBankPalette.btgTop,
    CajuiBankPalette.btgBottom,
    monogram: 'bt',
  ),

  /// Preto, referência do cartão XP.
  xp(
    'xp',
    'XP',
    CajuiBankPalette.xpTop,
    CajuiBankPalette.xpBottom,
    monogram: 'xp',
  ),

  /// Verde-petróleo, referência do cartão Sicoob.
  sicoob(
    'sicoob',
    'Sicoob',
    CajuiBankPalette.sicoobTop,
    CajuiBankPalette.sicoobBottom,
    monogram: 'sb',
  ),

  /// Verde-folha, referência do cartão Sicredi.
  sicredi(
    'sicredi',
    'Sicredi',
    CajuiBankPalette.sicrediTop,
    CajuiBankPalette.sicrediBottom,
    monogram: 'sc',
  ),

  /// Azul-noite, referência do cartão Digio.
  digio(
    'digio',
    'Digio',
    CajuiBankPalette.digioTop,
    CajuiBankPalette.digioBottom,
    monogram: 'dg',
  );

  new(
    this.slug,
    this.label,
    this.top,
    this.bottom, {
    this.monogram,
    this._darkInk = false,
  });

  /// A palavra que o app guarda.
  final String slug;

  /// O nome que a pessoa lê.
  final String label;

  /// O alto e o baixo do gradiente; nulos no [cajui], que segue o tema.
  final Color? top;

  /// Ver [top].
  final Color? bottom;

  /// As iniciais do banco, em minúsculas; nulo nas cores que não são de banco.
  final String? monogram;
  final bool _darkInk;

  /// Se é a cor de um banco.
  bool get isBank => monogram != null;

  /// A tinta legível sobre esta cor, escura nos tons claros. O [cajui] segue o
  /// tema, e sobre ele quem vale é `text.onAction`.
  Color get inkOn => _darkInk ? CajuiBankPalette.darkInk : ink;

  /// A tinta clara, dos tons do cerrado e dos bancos de cor escura.
  static const Color ink = CajuiCerradoPalette.ink;

  /// O tom de [slug]; o de sempre quando não há ou não se conhece.
  static CajuiCardSkin of(String? slug) =>
      values.where((skin) => skin.slug == slug).firstOrNull ?? cajui;

  /// A cor do banco cujo nome aparece em [name], ou nulo: "Nubank da casa" dá
  /// [nubank], e "Internacional" não é o Inter, porque vale a palavra inteira.
  static CajuiCardSkin? guess(String name) => values
      .where((skin) => skin.slug == CardSkinNames.slugIn(name))
      .firstOrNull;
}
