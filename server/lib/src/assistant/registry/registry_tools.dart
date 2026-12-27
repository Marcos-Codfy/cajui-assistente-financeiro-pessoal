import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/registry/card_registry.dart';
import 'package:server/src/assistant/registry/debt_registry.dart';
import 'package:server/src/assistant/registry/fixed_bill_registry.dart';
import 'package:server/src/assistant/registry/installment_registry.dart';
import 'package:server/src/assistant/registry/registry_form.dart';
import 'package:server/src/assistant/registry/registry_removal.dart';
import 'package:server/src/assistant/registry/registry_tool_catalog.dart';
import 'package:server/src/assistant/registry/registry_undo.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_outcome.dart';

/// Atende as ferramentas do cadastro: cartão, parcela, dívida e conta fixa.
///
/// Cadastrar, corrigir e apagar só montam a proposta (RN-1170). Desfazer grava
/// na hora, porque devolve o que a pessoa já tinha.
final class RegistryTools {
  /// Cria as ferramentas sobre [facts]. Com [hasForms], o cadastro a que
  /// falta um dado vira uma ficha para completar; sem isso — o app de ontem —
  /// ele é recusado, e a IA pergunta (RN-1202).
  new(MoneyFactWriter facts, {this.hasForms = false})
    : _writer = RegistryWriter(facts);

  /// Se o app sabe mostrar a ficha.
  final bool hasForms;

  final RegistryWriter _writer;

  /// Atende [call]; nulo quando a ferramenta não é do cadastro.
  Future<ToolOutcome>? run(ToolCall call) {
    if (call.name == RegistryToolCatalog.undo) {
      return RegistryUndo(_writer).undo(call.arguments);
    }
    final propose = _proposers[call.name];
    return propose == null ? null : _proposed(call, propose);
  }

  /// Assíncrono para a recusa chegar como falha do futuro, no mesmo lugar em
  /// que se esperam as das outras ferramentas.
  Future<ToolOutcome> _proposed(
    ToolCall call,
    Proposal Function(Map<String, Object?> args) propose,
  ) async => ToolOutcome.proposed(
    hasForms
        ? RegistryForm(_writer).of(call, propose)
        : propose(call.arguments).copyWith(request: call),
  );

  late final Map<String, Proposal Function(Map<String, Object?>)> _proposers = {
    RegistryToolCatalog.registerCard: CardRegistry(_writer).register,
    RegistryToolCatalog.correctCard: CardRegistry(_writer).correct,
    RegistryToolCatalog.registerInstallment: InstallmentRegistry(_writer)
        .register,
    RegistryToolCatalog.correctInstallment: InstallmentRegistry(_writer)
        .correct,
    RegistryToolCatalog.registerDebt: DebtRegistry(_writer).register,
    RegistryToolCatalog.correctDebt: DebtRegistry(_writer).correct,
    RegistryToolCatalog.registerBill: FixedBillRegistry(_writer).register,
    RegistryToolCatalog.correctBill: FixedBillRegistry(_writer).correct,
    RegistryToolCatalog.remove: RegistryRemoval(_writer).propose,
  };
}
