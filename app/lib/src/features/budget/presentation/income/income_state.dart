import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// O que a pessoa escolheu até agora na tela de recebimento, e o que a tela
/// oferece. `salaryId` nulo é entrada avulsa; `balance` diz se ela é o saldo
/// que já estava na conta, e não renda nova. `twin` é o recebimento de mesmo
/// valor já registrado por perto, que a tela mostra antes de somar outro.
typedef IncomeForm = ({
  Tender tender,
  int cents,
  String? salaryId,
  bool balance,
  LocalDate receivedOn,
  LocalDate today,
  List<IncomeSource> salaries,
  IncomeReceipt? twin,
});

/// Os estados da tela de recebimento. A tela faz `switch` exaustivo sobre
/// eles: estado novo sem desenho não compila (ADR-002).
///
/// Todos levam o formulário: ele continua à vista enquanto grava e enquanto
/// a tela sai — sumir com ele piscava o vazio.
@immutable
sealed class IncomeState {
  const new(this.form);

  /// O que está escolhido.
  final IncomeForm form;

  /// Só em dinheiro se escolhe entre o salário de alguém e a entrada
  /// avulsa: no vale, é sempre o crédito do mês (RN-1006).
  bool get showsKind => form.tender == Tender.cash;

  /// O campo "O que foi" só serve ao extra: o salário tem dono, e o saldo
  /// da conta tem o nome dele.
  bool get showsNote => form.salaryId == null && !form.balance;

  /// Valor zero não gera fato: o botão só liga com valor.
  bool get canSave => form.cents > 0;
}

/// A pessoa está preenchendo.
final class IncomeEditing extends IncomeState {
  /// Cria o estado de edição.
  const new(super.form);
}

/// O recebimento está sendo gravado. O botão segura o segundo toque.
final class IncomeSaving extends IncomeState {
  /// Cria o estado de gravação.
  const new(super.form);
}

/// Gravado. A tela fecha, com o som de guardado.
final class IncomeSaved extends IncomeState {
  /// Cria o estado final.
  const new(super.form);
}
