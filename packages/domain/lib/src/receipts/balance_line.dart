/// As linhas de saldo de um extrato, que nunca saem do aparelho com o valor
/// (RN-732).
abstract final class BalanceLine {
  /// A linha de saldo — "SALDO DO DIA", "SALDO ANTERIOR EM 30/09",
  /// "S A L D O", com ou sem a data na frente — tem todo valor trocado por
  /// `[SALDO]`. O rótulo sozinho não bastava: a data entre ele e o valor
  /// deixava o valor passar.
  static List<String> mask(List<String> lines) => [
    for (final line in lines)
      if (_balanceLine.hasMatch(line))
        line.replaceAll(_amount, '[SALDO]')
      else
        line,
  ];

  static final _balanceLine = RegExp(
    r'^\s*(?:\d{2}/\d{2}(?:/\d{2,4})?\s+)?s ?a ?l ?d ?o\b',
    caseSensitive: false,
  );

  static final _amount = RegExp(r'-?(?:R\$ ?)?-?\d[\d.]{0,14},\d{2}');
}
