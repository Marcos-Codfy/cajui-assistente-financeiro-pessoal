import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// O que a pessoa está conferindo: o valor, o dia, a moeda e de quem é o
/// salário — nulo é entrada avulsa (RN-133).
typedef IncomeForm = ({
  int cents,
  LocalDate? on,
  Tender tender,
  String? salaryId,
});

/// Os estados da tela de dinheiro que entrou (RN-758). A tela faz `switch`
/// exaustivo sobre eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class IncomeCaptureState {
  const new({
    required this.form,
    required this.inDoubt,
    required this.salaryChoices,
    required this.today,
    required this.canRecord,
    this.twin,
  });

  /// O que está nos campos agora.
  final IncomeForm form;

  /// Se só a IA achou que era dinheiro recebido: a tela pergunta, em vez de
  /// afirmar.
  final bool inDoubt;

  /// Os salários do plano que a pessoa pode marcar. Vazio quando entrou no
  /// vale: salário é sempre em dinheiro.
  final List<IncomeSource> salaryChoices;

  /// O dia de hoje, para o seletor de data.
  final LocalDate today;

  /// O recebimento de mesmo valor já registrado por perto (RN-222).
  final IncomeReceipt? twin;

  /// Se "Registrar entrada" acende: valor maior que zero, dia escolhido e
  /// nada sendo gravado.
  final bool canRecord;
}

/// A pessoa está conferindo os campos.
final class IncomeCaptureEditing extends IncomeCaptureState {
  /// Cria o estado de conferência.
  const new({
    required super.form,
    required super.inDoubt,
    required super.salaryChoices,
    required super.today,
    required super.canRecord,
    super.twin,
  });
}

/// A entrada está sendo gravada. Os botões seguram o segundo toque.
final class IncomeCaptureSaving extends IncomeCaptureState {
  /// Cria o estado de gravação.
  const new({
    required super.form,
    required super.inDoubt,
    required super.salaryChoices,
    required super.today,
  }) : super(canRecord: false);
}
