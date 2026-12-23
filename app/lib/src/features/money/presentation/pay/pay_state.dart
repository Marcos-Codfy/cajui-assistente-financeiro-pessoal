import 'package:cajui/src/features/money/presentation/pay/pay_form.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados de "Paguei". A tela faz `switch` exaustivo sobre eles
/// (ADR-002), e todos levam o formulário, que fica à vista enquanto grava.
@immutable
sealed class PayState {
  const new(this.form);

  /// O que está escolhido.
  final PayForm form;

  /// Sem valor ou sem forma de pagamento não há o que gravar.
  bool get canSave => form.cents > 0 && form.method != null;
}

/// A pessoa está conferindo.
final class PayEditing extends PayState {
  /// Cria o estado de edição. [problem] é o que impediu a última tentativa.
  const new(super.form, {this.problem});

  /// A falha de uma regra; nula quando não houve.
  final Failure? problem;
}

/// O pagamento está sendo gravado.
final class PaySaving extends PayState {
  /// Cria o estado de gravação.
  const new(super.form);
}

/// Gravado. A tela fecha.
final class PaySaved extends PayState {
  /// Cria o estado final.
  const new(super.form);
}
