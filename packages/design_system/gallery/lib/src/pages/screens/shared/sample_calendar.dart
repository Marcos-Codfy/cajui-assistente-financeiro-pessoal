/// O calendário da gallery, que vive em outubro de 2026: serve para dizer
/// quando um parcelamento termina, sem depender da data de verdade.
abstract final class SampleCalendar {
  static const _names = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];
  static const _october = 9;
  static const _year = 2026;

  /// O mês que vem [count] meses depois de outubro: "janeiro de 2027".
  static String after(int count) {
    final month = _october + count;
    return '${_names[month % 12]} de ${_year + month ~/ 12}';
  }
}
