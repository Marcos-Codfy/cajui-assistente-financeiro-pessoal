import 'package:domain/domain.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Os argumentos do cadastro, conferidos com os limites das telas do app.
abstract final class RegistryArgs {
  /// O teto de parcelas: quarenta anos. Acima disso é erro de leitura.
  static const maxInstallments = 480;

  /// O nome em [name], numa linha só e sem caractere invisível; `null`
  /// quando não veio. É texto de quem fala, e aparece na proposta.
  static String? name(
    Map<String, Object?> args,
    String name, {
    required int max,
  }) {
    final raw = args[name];
    if (raw is! String) return null;
    final line = ReceiptText.clean(raw)
        .replaceAll(RegExp('[*`#|\uff5c]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (line.isEmpty) return null;
    return line.length > max ? line.substring(0, max).trim() : line;
  }

  /// O nome obrigatório.
  static String requiredName(
    Map<String, Object?> args,
    String name, {
    required int max,
  }) =>
      RegistryArgs.name(args, name, max: max) ??
      (throw ToolRefusal('falta "$name": pergunte à pessoa'));

  /// O dia do mês em [name], de 1 a 31; `null` quando não veio.
  static int? day(Map<String, Object?> args, String name) {
    final day = _integer(args, name);
    if (day == null) return null;
    if (day < 1 || day > 31) {
      throw ToolRefusal('"$name" precisa ser um dia de 1 a 31, e veio $day');
    }
    return day;
  }

  /// O dia obrigatório.
  static int requiredDay(Map<String, Object?> args, String name) =>
      day(args, name) ??
      (throw ToolRefusal('falta "$name" (1 a 31): pergunte à pessoa'));

  /// Um valor em centavos, zero ou mais; `null` quando não veio.
  static Money? money(Map<String, Object?> args, String name) {
    final cents = _integer(args, name);
    if (cents == null) return null;
    if (cents < 0) throw ToolRefusal('"$name" não pode ser negativo');
    return Money.fromCents(cents);
  }

  /// Uma contagem de [min] a [maxInstallments]; `null` quando não veio.
  static int? count(Map<String, Object?> args, String name, {int min = 0}) {
    final count = _integer(args, name);
    if (count == null) return null;
    if (count < min || count > maxInstallments) {
      throw ToolRefusal(
        '"$name" precisa ficar entre $min e $maxInstallments, e veio $count',
      );
    }
    return count;
  }

  /// A contagem obrigatória.
  static int requiredCount(
    Map<String, Object?> args,
    String name, {
    int min = 0,
  }) =>
      count(args, name, min: min) ??
      (throw ToolRefusal('falta "$name": pergunte à pessoa'));

  /// Diferente de não ter vindo: o que veio e não é número volta como recusa,
  /// para não virar uma correção que ignora o pedido.
  static int? _integer(Map<String, Object?> args, String name) {
    if (args[name] == null) return null;
    return ToolArgs.integer(args, name) ??
        (throw ToolRefusal('"$name" precisa ser um número inteiro'));
  }
}
