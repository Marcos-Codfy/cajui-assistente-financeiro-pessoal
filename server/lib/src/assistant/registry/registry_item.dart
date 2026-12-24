import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Os itens do cadastro que a conversa apaga e devolve.
enum RegistryItem {
  /// Cartão de crédito.
  card('cartao'),

  /// Parcela de compra que começou antes do app.
  installment('parcela'),

  /// Dívida fora do cartão.
  debt('divida'),

  /// Conta fixa ou assinatura.
  fixedBill('conta_fixa');

  new(this.wire);

  /// Como a ferramenta chama o item, no argumento `tipo`.
  final String wire;

  /// Os nomes, para a descrição da ferramenta e para a recusa.
  static List<String> get names => [for (final item in values) item.wire];

  /// O item do argumento `tipo` de [args].
  static RegistryItem parse(Map<String, Object?> args) {
    final said = ToolArgs.required(args, 'tipo');
    return values.where((item) => item.wire == said).firstOrNull ??
        (throw ToolRefusal(
          'tipo desconhecido: "$said"; use ${names.join(', ')}',
        ));
  }
}
