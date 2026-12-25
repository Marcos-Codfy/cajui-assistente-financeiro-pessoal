import 'package:api_contract/src/app_screen.dart';
import 'package:api_contract/src/app_setting.dart';
import 'package:api_contract/src/entry_codec.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Algo que o app desenha ou faz junto da resposta da Juju (RN-1200).
///
/// Leva só o tipo e os parâmetros, nunca um valor em dinheiro: os números
/// saem do domínio, no aparelho, e por isso são sempre os da tela.
@immutable
sealed class AnswerPiece {
  const new();

  /// O cabeçalho com que o app diz que sabe desenhar as peças. É cabeçalho, e
  /// não campo do pedido, porque o servidor de antes recusa campo que não
  /// conhece e ignora cabeçalho.
  static const header = 'x-cajui-pecas';

  /// Lê a peça de [json]; `null` para tipo que este app ainda não conhece,
  /// que é ignorado sem derrubar a resposta.
  static AnswerPiece? read(Object? json) => switch (json) {
    {'tipo': 'contas'} => const BillsPiece(),
    {'tipo': 'relatorio', 'mes': final String month} => _report(month),
    {'tipo': 'ajuste', 'ajuste': final Object name, 'valor': final String to} =>
      _setting(AppSetting.parse(name), to),
    {'tipo': 'tela', 'tela': final Object name} => _screen(
      AppScreen.parse(name),
      json['id'],
    ),
    _ => null,
  };

  static AnswerPiece? _report(String month) {
    try {
      return ReportPiece(EntryCodec.parseMonth(month));
    } on FormatException {
      return null;
    }
  }

  static AnswerPiece? _setting(AppSetting? setting, String value) =>
      setting != null && setting.options.contains(value)
      ? SettingPiece(setting, value)
      : null;

  static AnswerPiece? _screen(AppScreen? screen, Object? id) {
    final item = id is String ? id : null;
    if (screen == null || screen.needsItem && item == null) return null;
    return ScreenPiece(screen, itemId: item);
  }

  /// A peça como vai para o app.
  Map<String, Object?> toJson();
}

/// As contas em aberto, com o "Paguei" em cada uma (RN-1201).
final class BillsPiece extends AnswerPiece {
  /// Cria a peça.
  const new();

  @override
  Map<String, Object?> toJson() => const {'tipo': 'contas'};
}

/// O relatório de [month] (RN-1205).
final class ReportPiece extends AnswerPiece {
  /// Cria a peça.
  const new(this.month);

  /// O mês do relatório.
  final BudgetMonth month;

  @override
  Map<String, Object?> toJson() => {'tipo': 'relatorio', 'mes': '$month'};
}

/// Um ajuste a mudar (RN-1206).
final class SettingPiece extends AnswerPiece {
  /// Cria a peça.
  const new(this.setting, this.value);

  /// Qual ajuste.
  final AppSetting setting;

  /// O valor novo, um dos de [AppSetting.options].
  final String value;

  @override
  Map<String, Object?> toJson() => {
    'tipo': 'ajuste',
    'ajuste': setting.wire,
    'valor': value,
  };
}

/// Uma tela a abrir (RN-1207).
final class ScreenPiece extends AnswerPiece {
  /// Cria a peça.
  const new(this.screen, {this.itemId});

  /// Qual tela.
  final AppScreen screen;

  /// O cartão ou a dívida que ela mostra.
  final String? itemId;

  @override
  Map<String, Object?> toJson() => {
    'tipo': 'tela',
    'tela': screen.wire,
    'id': ?itemId,
  };
}
