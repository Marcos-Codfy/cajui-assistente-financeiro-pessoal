import 'package:cajui/src/features/auth/application/household_key_store.dart';
import 'package:server/demo.dart';

/// A chave de acesso do app de demonstração: a do servidor que ele leva
/// dentro, conhecida e fixa. Instalar é entrar, como no APK de uso.
final class DemoAccessKey implements HouseholdKeyStore {
  /// Cria a porta.
  const new();

  @override
  String? read() => DemoServer.accessKey;

  @override
  Future<void> write(String key) async {}

  @override
  Future<void> forget() async {}

  @override
  Stream<void> get changes => const Stream.empty();
}
