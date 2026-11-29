import 'package:design_system/design_system.dart';

/// Um comprovante lido, como a conferência o recebe: o que a leitura
/// preencheu, com que certeza, e o que ela deixou em dúvida.
///
/// Os nomes e os valores são inventados. Mora à parte da tela para que cada
/// estado da conferência seja só um jeito diferente de preencher isto.
class CaptureSample {
  /// Cria o comprovante lido.
  const new({
    required this.cents,
    required this.description,
    required this.confidence,
    this.category,
    this.method,
    this.amountCandidates = const [],
    this.alternatives = const [],
    this.warnings = const [],
    this.otherDay,
  });

  /// O valor lido; zero quando a leitura não achou.
  final int cents;

  /// O que foi: o nome do lugar, como a leitura arrumou.
  final String description;

  /// O quanto a leitura confia na categoria.
  final CajuiConfidenceLevel confidence;

  /// A categoria no campo: a proposta, ou a candidata mais provável.
  final String? category;

  /// Por onde foi pago, quando a leitura achou.
  final String? method;

  /// Os valores sem rótulo, quando há mais de um (RN-753).
  final List<int> amountCandidates;

  /// As outras categorias que o lugar sugere, além da que está no campo.
  final List<String> alternatives;

  /// Os avisos acima dos campos: repetido, já lançado, entre contas da
  /// casa, de outro mês.
  final List<CajuiNotice> warnings;

  /// O dia, quando não é hoje nem ontem: "seg., 28 de set.".
  final String? otherDay;

  /// O que o botão principal diz: o que falta, ou "Lançar".
  String get submitLabel => cents <= 0 ? 'Falta o valor' : 'Lançar';
}
