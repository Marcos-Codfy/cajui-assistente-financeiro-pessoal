import 'package:api_contract/api_contract.dart';
import 'package:meta/meta.dart';

/// Um ajuste que a Juju mudou pela conversa, com o valor de antes: é ele que
/// o Desfazer devolve (RN-1206).
@immutable
final class SettingChange {
  /// Cria o registro da mudança.
  const new({required this.setting, required this.before, required this.after});

  /// Qual ajuste.
  final AppSetting setting;

  /// O valor que estava em vigor.
  final String before;

  /// O valor pedido.
  final String after;
}
