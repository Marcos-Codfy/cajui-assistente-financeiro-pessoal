import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/registry/registry_receipt.dart';

/// A confirmação falada do que acabou de ser gravado, escrita pelo servidor.
///
/// Na conversa por voz, a frase da IA só vinha numa segunda chamada, depois
/// da gravação: mais um segundo de silêncio (23/12/2026). Quem sabe se
/// gravou é o servidor, então ele mesmo confirma, na hora, e a IA só
/// acrescenta o que faltar.
abstract final class WriteReceipt {
  /// A frase que confirma [action].
  static String of(AssistantAction action) {
    final label = action.label;
    final amount = PlainMoney.of(Money.fromCents(action.amountCents));
    return switch (action.kind) {
      'recorded' => 'Lancei $amount: $label.',
      'cancelled' => 'Cancelei o lançamento: $label, $amount.',
      'income' => 'Registrei a entrada de $amount: $label.',
      'paidDown' => 'Abati $amount: $label.',
      'balance' => 'Anotei o saldo do banco: $amount.',
      'settled' || 'linked' => 'Marquei como paga: $label, $amount.',
      'goal' => '$label salva: $amount.',
      'saved' => '$label, $amount.',
      'corrected' => 'Corrigi: $label, $amount.',
      'incomeUndone' => 'Desfiz essa entrada.',
      'note' => 'Anotei: ${_ended(label)}',
      'noteClosed' => 'Encerrei a anotação: ${_ended(label)}',
      _ =>
        RegistryReceipt.of(action.kind, label, amount) ??
            'Pronto, gravei: ${_ended(label)}',
    };
  }

  /// O texto da pessoa, com um ponto final só.
  static String _ended(String text) =>
      RegExp(r'[.!?]$').hasMatch(text) ? text : '$text.';
}
