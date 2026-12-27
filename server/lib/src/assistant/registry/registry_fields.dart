import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/proposal/proposal_field.dart';
import 'package:server/src/assistant/proposal/proposal_field_kind.dart';
import 'package:server/src/assistant/registry/registry_tool_catalog.dart';

/// Os dados de cada cadastro novo, na ordem em que a Juju os pergunta.
///
/// O rótulo é o mesmo da linha que o cadastro escreve: é por ele que a linha
/// pronta vira um campo que se corrige com um toque.
abstract final class RegistryFields {
  /// O cartão da parcela.
  static const card = 'cartao_id';

  /// A categoria da conta.
  static const category = 'categoria_id';

  /// O total de parcelas.
  static const total = 'total_parcelas';

  static const _paid = 'parcelas_pagas';
  static const _installment = 'valor_parcela_centavos';
  static const _dueDay = 'dia_vencimento';

  static const _card = [
    ProposalField(
      name: 'nome',
      label: 'Nome',
      kind: ProposalFieldKind.text,
      question: 'Qual é o nome do cartão?',
    ),
    ProposalField(
      name: 'dia_fechamento',
      label: 'Fechamento',
      kind: ProposalFieldKind.day,
      question: 'Em que dia a fatura fecha?',
    ),
    ProposalField(
      name: _dueDay,
      label: 'Vencimento',
      kind: ProposalFieldKind.day,
      question: 'Em que dia a fatura vence?',
    ),
    ProposalField(
      name: 'limite_centavos',
      label: 'Limite',
      kind: ProposalFieldKind.money,
      question: 'Qual é o limite?',
    ),
  ];

  static const _purchase = [
    ProposalField(
      name: 'descricao',
      label: 'Compra',
      kind: ProposalFieldKind.text,
      question: 'O que você comprou?',
    ),
    ProposalField(
      name: card,
      label: 'Cartão',
      kind: ProposalFieldKind.choice,
      question: 'Em qual cartão foi?',
    ),
    ProposalField(
      name: _installment,
      label: 'Valor da parcela',
      kind: ProposalFieldKind.money,
      question: 'De quanto é cada parcela?',
    ),
    ProposalField(
      name: total,
      label: 'Total de parcelas',
      kind: ProposalFieldKind.count,
      question: 'São quantas parcelas ao todo?',
      derived: {'Próxima fatura', 'Parcelas pagas', 'Termina em'},
    ),
    ProposalField(
      name: _paid,
      label: 'Parcelas pagas',
      kind: ProposalFieldKind.count,
      question: 'Quantas parcelas você já pagou?',
      derived: {'Próxima fatura'},
    ),
  ];

  static const _debt = [
    ProposalField(
      name: 'credor',
      label: 'Credor',
      kind: ProposalFieldKind.text,
      question: 'Para quem é a dívida?',
    ),
    ProposalField(
      name: _installment,
      label: 'Valor da parcela',
      kind: ProposalFieldKind.money,
      question: 'De quanto é a parcela?',
    ),
    ProposalField(
      name: total,
      label: 'Total de parcelas',
      kind: ProposalFieldKind.count,
      question: 'São quantas parcelas ao todo?',
      derived: {'Próxima fatura', 'Parcelas pagas', 'Termina em'},
    ),
    ProposalField(
      name: _dueDay,
      label: 'Vencimento',
      kind: ProposalFieldKind.day,
      question: 'Em que dia ela vence?',
    ),
  ];

  static const _bill = [
    ProposalField(
      name: 'nome',
      label: 'Conta',
      kind: ProposalFieldKind.text,
      question: 'Qual é a conta?',
    ),
    ProposalField(
      name: 'valor_centavos',
      label: 'Valor',
      kind: ProposalFieldKind.money,
      question: 'De quanto ela costuma ser?',
    ),
    ProposalField(
      name: _dueDay,
      label: 'Vencimento',
      kind: ProposalFieldKind.day,
      question: 'Em que dia ela vence?',
    ),
    ProposalField(
      name: category,
      label: 'Categoria',
      kind: ProposalFieldKind.choice,
      question: 'Em que categoria ela entra?',
    ),
  ];

  static const Map<String, List<ProposalField>> _byTool = {
    RegistryToolCatalog.registerCard: _card,
    RegistryToolCatalog.registerInstallment: _purchase,
    RegistryToolCatalog.registerDebt: _debt,
    RegistryToolCatalog.registerBill: _bill,
  };

  /// O limite do cartão é de quem quiser dizer: mostra o campo, e não cobra.
  static const _optional = {'limite_centavos'};

  /// Os campos do cadastro [tool]; vazio nas outras ferramentas.
  static List<ProposalField> of(String tool) => _byTool[tool] ?? const [];

  /// Se [field] é obrigatório e ainda não veio em [call].
  static bool isMissing(ToolCall call, ProposalField field) {
    final args = call.arguments;
    if (_optional.contains(field.name)) return false;
    if (_has(args, field.name)) return false;
    // "A próxima é a quarta" responde quantas foram pagas.
    if (field.name == _paid) return !_has(args, 'proxima_parcela');
    // A dívida medida pelo saldo não tem parcelas a perguntar.
    final byBalance =
        call.name == RegistryToolCatalog.registerDebt &&
        _has(args, 'saldo_centavos');
    return !byBalance || field.name == 'credor';
  }

  static bool _has(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        null => false,
        final String text => text.trim().isNotEmpty,
        _ => true,
      };
}
