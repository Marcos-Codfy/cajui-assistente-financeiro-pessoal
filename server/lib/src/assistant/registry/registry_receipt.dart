/// A confirmação falada do que mudou no cadastro. Só é escrita depois da
/// gravação (RN-1157).
abstract final class RegistryReceipt {
  /// A frase da ação [kind] sobre [label], no valor [amount] já por extenso;
  /// `null` quando a ação não é do cadastro.
  static String? of(String kind, String label, String amount) => switch (kind) {
    'cardSaved' => 'Guardei o cartão $label.',
    'cardCorrected' => 'Corrigi o cartão $label.',
    'cardRemoved' => 'Apaguei o cartão $label do cadastro.',
    'installmentSaved' => 'Guardei: $label, $amount por mês.',
    'installmentCorrected' => 'Corrigi: $label, $amount por mês.',
    'installmentRemoved' => 'Apaguei a parcela $label.',
    'debtSaved' => 'Guardei a dívida $label.',
    'debtCorrected' => 'Corrigi a dívida $label.',
    'debtRemoved' => 'Apaguei a dívida $label do cadastro.',
    'billSaved' => 'Guardei a conta $label, $amount por mês.',
    'billCorrected' => 'Corrigi a conta $label, $amount por mês.',
    'billRemoved' => 'Encerrei a conta $label.',
    'registryUndone' => 'Desfiz a última mudança em $label.',
    'paymentUndone' => 'Desfiz o pagamento: $label, $amount.',
    _ => null,
  };
}
