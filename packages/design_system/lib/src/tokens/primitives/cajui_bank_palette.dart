import 'dart:ui' show Color;

/// As cores de referência dos bancos no plástico do cartão: cada par é o alto
/// e o baixo do gradiente.
///
/// São aproximações, escolhidas para a pessoa reconhecer o cartão de relance e
/// para o texto passar de 4,5:1 com o brilho por cima. Os nomes e as marcas
/// pertencem aos seus donos; o pacote não traz logotipo de nenhum deles.
abstract final class CajuiBankPalette {
  /// Roxo, o alto do cartão Nubank.
  static const nubankTop = Color(0xFF8A1BD1);

  /// O baixo do cartão Nubank.
  static const nubankBottom = Color(0xFF5A0C8F);

  /// Azul-claro, o alto do cartão Neon.
  static const neonTop = Color(0xFF1FB6F5);

  /// O baixo do cartão Neon.
  static const neonBottom = Color(0xFF0A9BE0);

  /// Laranja, o alto do cartão Itaú.
  static const itauTop = Color(0xFFF07800);

  /// O baixo do cartão Itaú.
  static const itauBottom = Color(0xFFDB6200);

  /// Azul, o alto do cartão Mercado Pago.
  static const mercadoPagoTop = Color(0xFF0066AC);

  /// O baixo do cartão Mercado Pago.
  static const mercadoPagoBottom = Color(0xFF004A86);

  /// Laranja mais claro, o alto do cartão Inter.
  static const interTop = Color(0xFFFF8A1F);

  /// O baixo do cartão Inter.
  static const interBottom = Color(0xFFEA6D00);

  /// Grafite quase preto, o alto do cartão C6 Bank.
  static const c6Top = Color(0xFF3A3A3C);

  /// O baixo do cartão C6 Bank.
  static const c6Bottom = Color(0xFF141416);

  /// Verde, o alto do cartão PicPay.
  static const picpayTop = Color(0xFF0F7139);

  /// O baixo do cartão PicPay.
  static const picpayBottom = Color(0xFF0A5A2C);

  /// Vermelho, o alto do cartão Santander.
  static const santanderTop = Color(0xFFD10A11);

  /// O baixo do cartão Santander.
  static const santanderBottom = Color(0xFF8C0308);

  /// Vermelho-vinho, o alto do cartão Bradesco.
  static const bradescoTop = Color(0xFFC0143C);

  /// O baixo do cartão Bradesco.
  static const bradescoBottom = Color(0xFF7D0A35);

  /// Amarelo, o alto do cartão Banco do Brasil.
  static const bancoDoBrasilTop = Color(0xFFF7DC1F);

  /// O baixo do cartão Banco do Brasil.
  static const bancoDoBrasilBottom = Color(0xFFE3B900);

  /// Azul fechado, o alto do cartão Caixa.
  static const caixaTop = Color(0xFF0A64AD);

  /// O baixo do cartão Caixa.
  static const caixaBottom = Color(0xFF063F73);

  /// Amarelo-ouro, o alto do cartão Will Bank.
  static const willBankTop = Color(0xFFFFD91A);

  /// O baixo do cartão Will Bank.
  static const willBankBottom = Color(0xFFF2B600);

  /// Verde-limão, o alto do cartão PagBank.
  static const pagbankTop = Color(0xFF8FD14A);

  /// O baixo do cartão PagBank.
  static const pagbankBottom = Color(0xFF55A630);

  /// Verde vivo, o alto do cartão Next.
  static const nextTop = Color(0xFF23E07A);

  /// O baixo do cartão Next.
  static const nextBottom = Color(0xFF12B45C);

  /// Azul-marinho, o alto do cartão BTG Pactual.
  static const btgTop = Color(0xFF1B3F86);

  /// O baixo do cartão BTG Pactual.
  static const btgBottom = Color(0xFF0A1F4A);

  /// Preto, o alto do cartão XP.
  static const xpTop = Color(0xFF2B2B2B);

  /// O baixo do cartão XP.
  static const xpBottom = Color(0xFF0B0B0B);

  /// Verde-petróleo, o alto do cartão Sicoob.
  static const sicoobTop = Color(0xFF0A6B66);

  /// O baixo do cartão Sicoob.
  static const sicoobBottom = Color(0xFF043F3E);

  /// Verde-folha, o alto do cartão Sicredi.
  static const sicrediTop = Color(0xFF267020);

  /// O baixo do cartão Sicredi.
  static const sicrediBottom = Color(0xFF195A14);

  /// Azul-noite, o alto do cartão Digio.
  static const digioTop = Color(0xFF1F3A8A);

  /// O baixo do cartão Digio.
  static const digioBottom = Color(0xFF101F52);

  /// A tinta sobre as cores claras: amarelo, laranja, verde vivo.
  static const darkInk = Color(0xFF241A10);

  /// A plaquinha da marca. É branca nos dois temas, como um adesivo colado no
  /// cartão: a cor do banco é que muda em volta dela.
  static const plate = Color(0xFFFFFFFF);
}
