import 'package:domain/domain.dart';

/// As contas fixas e assinaturas do plano, com o id que as ferramentas de
/// corrigir e apagar pedem (RN-1175).
abstract final class FixedBillContext {
  /// Quantas acompanham a pergunta. O contexto não cresce com o plano
  /// (RN-912); as que ficam de fora se acham pelo nome.
  static const maxInContext = 20;

  /// As contas de [finances], com os nomes passados por [clean].
  static Map<String, Object?> of(
    Finances finances, {
    required String Function(String text) clean,
  }) {
    final lines = [
      for (final line in finances.plan.lines)
        if (line.group != LineGroup.dayToDay) line,
    ];
    return {
      'contas_fixas': [
        for (final line in lines.take(maxInContext))
          {
            'id': line.id,
            'nome': clean(line.name),
            'valor': MoneyFormat.brl(line.amount),
            'dia': ?line.dueDay,
          },
      ],
      if (lines.length > maxInContext) 'ha_mais_contas_fixas': true,
    };
  }
}
