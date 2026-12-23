import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// O que está escolhido em "Paguei", e o que a tela oferece.
@immutable
final class PayForm {
  /// Cria o formulário.
  const new({
    required this.cents,
    required this.on,
    required this.today,
    this.method,
    this.methods = const [],
    this.likely,
  });

  /// O valor pago, em centavos.
  final int cents;

  /// Por onde saiu; nulo enquanto o livro não abriu.
  final PaymentMethod? method;

  /// O dia do pagamento.
  final LocalDate on;

  /// Hoje.
  final LocalDate today;

  /// As formas de pagamento oferecidas.
  final List<PaymentMethod> methods;

  /// Um lançamento que parece ser este pagamento (RN-1135).
  final Entry? likely;

  /// O mesmo formulário com as partes dadas trocadas.
  PayForm copyWith({int? cents, PaymentMethod? method, LocalDate? on}) =>
      PayForm(
        cents: cents ?? this.cents,
        method: method ?? this.method,
        on: on ?? this.on,
        today: today,
        methods: methods,
        likely: likely,
      );
}
