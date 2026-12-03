import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Uma forma de pagamento por onde o dinheiro pode voltar, com o rótulo do
/// botão já pronto: "Voltou por Nubank".
typedef ReversalMethod = ({String id, String label});

/// Os estados da tela de estorno. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class ReversalState {
  const new();
}

/// A pessoa está preenchendo — ou o estorno está sendo gravado, com o botão
/// girando ([saving]).
final class ReversalEditing extends ReversalState {
  /// Cria o formulário.
  const new({
    required this.entry,
    required this.methods,
    required this.methodId,
    required this.cents,
    required this.on,
    required this.today,
    this.problem,
    this.revision = 0,
    this.saving = false,
  });

  /// A compra de onde o dinheiro voltou.
  final Entry entry;

  /// As formas de pagamento da compra. Só aparecem para escolher quando são
  /// mais de uma: o estorno volta pela mesma forma da linha (RN-211).
  final List<ReversalMethod> methods;

  /// Por onde o dinheiro voltou.
  final String methodId;

  /// Quanto voltou, em centavos.
  final int cents;

  /// O dia em que voltou.
  final LocalDate on;

  /// O dia de hoje, que limita a escolha do dia.
  final LocalDate today;

  /// A recusa da última tentativa, já com a frase do catálogo.
  final PresentedError? problem;

  /// Sobe quando o app troca o valor, para o campo renascer com ele.
  final int revision;

  /// Se o estorno está sendo gravado.
  final bool saving;

  /// Se a compra foi paga por mais de uma forma.
  bool get isSplit => methods.length > 1;

  /// Se dá para tocar em "Registrar estorno".
  bool get canSave => cents > 0;

  static const Object _keep = Object();

  /// O mesmo formulário com o que mudou. [problem] só muda quando é dado:
  /// `null` dado de propósito limpa a recusa.
  ReversalEditing copyWith({
    String? methodId,
    int? cents,
    LocalDate? on,
    LocalDate? today,
    Object? problem = _keep,
    int? revision,
    bool? saving,
  }) => ReversalEditing(
    entry: entry,
    methods: methods,
    methodId: methodId ?? this.methodId,
    cents: cents ?? this.cents,
    on: on ?? this.on,
    today: today ?? this.today,
    problem: identical(problem, _keep)
        ? this.problem
        : problem as PresentedError?,
    revision: revision ?? this.revision,
    saving: saving ?? this.saving,
  );
}

/// Gravado. A tela fecha; até sumir, segue mostrando o que foi preenchido
/// em [form].
final class ReversalSaved extends ReversalState {
  /// Cria o estado final.
  const new(this.form);

  /// O formulário como estava ao gravar.
  final ReversalEditing form;
}
