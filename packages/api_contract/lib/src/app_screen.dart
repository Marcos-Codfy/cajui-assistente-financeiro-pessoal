/// As telas que a Juju sabe abrir (RN-1207).
enum AppScreen {
  /// O mês: o que entra, o que sai e o saldo.
  month('meu_mes'),

  /// Os meses fechados.
  history('meses_fechados'),

  /// O saldo e o que falta pagar.
  money('meu_dinheiro'),

  /// Renda, contas fixas e assinaturas.
  bills('minhas_contas'),

  /// O vale alimentação.
  voucher('vale'),

  /// A lista de lançamentos.
  entries('lancamentos'),

  /// A carteira de cartões.
  cards('cartoes'),

  /// A fatura de um cartão.
  statement('fatura', needsItem: true),

  /// A lista de dívidas.
  debts('dividas'),

  /// O detalhe de uma dívida.
  debt('divida', needsItem: true),

  /// As metas.
  goals('metas'),

  /// Os combinados e as lembranças.
  notes('anotacoes'),

  /// O relatório.
  report('relatorio'),

  /// Os Ajustes.
  settings('ajustes'),

  /// A leitura das notificações do banco.
  noticeHealth('leitura_de_notificacoes'),

  /// A chave de acesso. A Juju só leva até lá: quem mexe é a pessoa.
  accessKey('chave_de_acesso'),

  /// A voz da Juju.
  jujuVoice('voz_da_juju'),

  /// O que é cada número.
  help('ajuda');

  new(this.wire, {this.needsItem = false});

  /// Como a tela viaja.
  final String wire;

  /// Se ela só abre com o item que vai mostrar.
  final bool needsItem;

  /// A tela escrita como [wire]; `null` quando não existe.
  static AppScreen? parse(Object? wire) =>
      values.where((screen) => screen.wire == wire).firstOrNull;
}
