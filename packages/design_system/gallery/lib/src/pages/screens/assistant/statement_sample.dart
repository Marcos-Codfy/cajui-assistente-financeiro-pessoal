import 'package:design_system/design_system.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';

/// O extrato de outubro conferido com a Juju (RN-1100 a RN-1120), com as
/// frases que o domínio monta (`StatementWords`) já preenchidas, na ordem e
/// com as palavras que o app usa.
///
/// As contas fecham entre si: 77 movimentações lidas são 56 gastos, 2
/// entradas — o salário e o freela, o que entra no Início —, 3 parcelas de
/// compras de outros meses, 3 pagamentos de fatura, 8 transferências entre
/// contas, 4 que já estavam no Cajui e o Pix em dúvida. Entram em "Pode
/// lançar" os gastos certos e as entradas: 57, mais as parcelas se a
/// pessoa mandar lançar, a categoria em dúvida respondida e o Pix se ele
/// virar gasto.
///
/// Os valores passam pelo formatador, como os do domínio: o espaço depois
/// do "R$" não quebra linha. Os nomes são inventados.
abstract final class StatementSample {
  static String _brl(int cents) => BrlFormatter.format(cents);

  /// Enquanto o arquivo abre, antes de se saber quantas páginas há.
  static const opening = 'Abrindo o extrato…';

  /// A leitura, uma página por vez (RN-1102).
  static const reading = 'Lendo a página 3 de 7…';

  /// Enquanto o lote é gravado.
  static const saving = 'Lançando…';

  /// A falha da leitura sem rede: o texto do catálogo (E-NET-01), no
  /// contexto da captura.
  static const offline =
      'Sem conexão agora. Ler o extrato só funciona com internet, porque a '
      'resposta vem do servidor. Seus números continuam no painel.';

  /// O resumo que abre a conversa (RN-1112).
  static String get summary =>
      'Li 77 movimentações de 1 a 31 de outubro. 56 gastos, '
      '${_brl(196840)}; 2 entradas, ${_brl(HomeNumbers.income)}. 3 '
      'pagamentos de fatura e 8 transferências entre contas não contam. 4 já '
      'estavam no Cajui. 2 ficaram em dúvida: pergunto depois dos blocos. 3 '
      'parcelas de compras de outros meses: pergunto no fim.';

  /// A pergunta do cartão, quando há mais de um cadastrado (RN-1114).
  static const whichCard =
      'As compras no cartão deste extrato são de qual cartão?';

  /// Os cartões cadastrados.
  static const List<String> cards = ['Cartão Pequi', 'Cartão Ipê'];

  /// A pergunta das parcelas de outros meses (RN-1111).
  static String get installments =>
      '3 parcelas de compras de outros meses, ${_brl(42000)} — lanço como '
      'gasto deste mês?';

  /// Quantas parcelas.
  static const installmentCount = 3;

  /// As parcelas, na lista curta.
  static List<CajuiPromptRow> get installmentRows => _rows(const [
    ('03/10', 'Loja Cerrado 3/10', 18000),
    ('11/10', 'Magazine Ipê 2/6', 15000),
    ('19/10', 'Ótica Pequi 4/5', 9000),
  ]);

  /// O maior bloco de categoria (RN-1113). Os nomes vêm do maior valor para
  /// o menor, como o app ordena o bloco.
  static String get market =>
      'Mercado — 12 compras, ${_brl(124000)}: Assaí, Atacadão, Carrefour e '
      'mais 9. Confere?';

  /// As compras do bloco Mercado, do maior valor para o menor; somam
  /// R$ 1.240,00.
  static const List<(String, String, int)> marketLines = [
    ('02/10', 'Assaí', 31240),
    ('04/10', 'Atacadão', 26890),
    ('13/10', 'Carrefour', 12470),
    ('06/10', 'Pão de Açúcar', 9630),
    ('23/10', 'Empório Pequi', 8140),
    ('30/10', 'Supermercado Buriti', 7830),
    ('20/10', 'Dia', 6420),
    ('10/10', 'Mercado do Bairro', 5860),
    ('27/10', 'Feira da Asa Sul', 4500),
    ('08/10', 'Sacolão Ipê', 4280),
    ('15/10', 'Hortifruti Cerrado', 3750),
    ('18/10', 'Mercadinho São José', 2990),
  ];

  /// As linhas do bloco, como a lista curta da fala: "02/10 · Assaí".
  static List<CajuiPromptRow> get marketRows => _rows(marketLines);

  static List<CajuiPromptRow> _rows(List<(String, String, int)> lines) => [
    for (final (day, name, cents) in lines)
      (label: '$day · $name', value: _brl(cents)),
  ];

  /// A pergunta de categoria de uma compra do bloco, depois de "Corrigir":
  /// cada linha vira uma pergunta (RN-1113).
  static String correction(int index) {
    final (day, name, cents) = marketLines[index];
    return '$name, ${_brl(cents)}, em $day. Qual é a categoria?';
  }

  /// A dúvida de tipo: o nome de verdade só aparece no celular (RN-1106).
  static String get kindQuestion => '$_pix O que foi?';

  static String get _pix => 'Pix para João P Silva, ${_brl(15000)}, em 12/10.';

  /// As respostas de tipo (RN-1114).
  static const List<String> kinds = [
    expense,
    'Alguém da casa',
    'Conta minha',
    skip,
  ];

  /// A resposta que faz o Pix virar gasto — e aí a Juju pergunta a
  /// categoria dele.
  static const expense = 'É um gasto';

  /// A resposta que tira a linha do lote.
  static const skip = 'Não lançar';

  /// A resposta que mostra todas as categorias.
  static const other = 'Outra';

  /// A categoria do Pix que virou gasto.
  static String get pixQuestion => '$_pix Qual é a categoria?';

  /// As mais pesadas do extrato, até quatro (RN-1114).
  static const List<String> top = [
    'Mercado',
    'Restaurante e lanche',
    'Transporte',
    'Casa',
  ];

  /// Todas as categorias do cadastro, depois de "Outra".
  static const List<String> all = [
    'Mercado',
    'Padaria',
    'Restaurante e lanche',
    'Transporte',
    'Casa',
    'Farmácia',
    'Lazer',
    'Outros',
  ];

  /// A dúvida de categoria.
  static String get categoryQuestion =>
      'Padaria Boa Vista, ${_brl(1850)}, em 05/10. Qual é a categoria?';

  /// O palpite da leitura primeiro, e depois as do topo do extrato.
  static const List<String> padaria = [
    'Padaria',
    'Mercado',
    'Restaurante e lanche',
    'Transporte',
  ];

  /// O que já estava no Cajui e ficou fora do lote (RN-1112).
  static const already =
      '4 movimentações já estavam no Cajui e ficaram de fora. Confere?';

  /// Quantas já estavam.
  static const alreadyCount = 4;

  /// As que já estavam, na ordem do extrato.
  static List<CajuiPromptRow> get alreadyRows => _rows(const [
    ('01/10', 'Streaming Tela', 3990),
    ('05/10', 'Corrida Já', 2350),
    ('09/10', 'Farmácia Vida', 4790),
    ('21/10', 'Lanche em Casa', 5280),
  ]);

  /// Quantos entram sem responder nada.
  static const sureCount = 57;

  /// Tudo respondido.
  static String ready(int count) =>
      'Tudo conferido: $count lançamentos prontos para entrar.';

  /// O botão que grava o lote (RN-1115).
  static String launch(int count) => 'Pode lançar ($count)';

  /// Depois de gravar (RN-1118).
  static String done(int count) =>
      'Lancei $count lançamentos. Se algo não estiver certo, dá para '
      'desfazer tudo.';

  /// A pergunta do fim, com "Pronto" e "Desfazer tudo".
  static const settle = 'Fica assim?';

  /// Depois de desfazer o lote inteiro (RN-1119).
  static String undone(int count) => 'Desfiz os $count lançamentos.';
}
