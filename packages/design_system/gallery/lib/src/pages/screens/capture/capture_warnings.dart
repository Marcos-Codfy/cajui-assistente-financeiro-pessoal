import 'package:design_system/design_system.dart';

/// Os avisos da conferência, com as frases do app: o comprovante parece já
/// estar no livro, ou parece não ser gasto.
///
/// Todos são aviso, nunca bloqueio: "Lançar" continua no pé da tela. O que
/// cada um oferece é o caminho curto para a resposta mais provável.
abstract final class CaptureWarnings {
  static void _nothing() {}

  static String _brl(int cents) => BrlFormatter.format(cents);

  static const _twice =
      'Se for o mesmo, lançar de novo conta o dinheiro duas vezes.';

  static const _same = CajuiNoticeAction(
    label: 'É o mesmo — não lançar',
    onPressed: _nothing,
  );

  static const _another = CajuiNoticeAction(
    label: 'É outro — lançar',
    onPressed: _nothing,
  );

  /// Mesmo valor, mesmo dia e mesmo lugar (RN-221). Dois cafés iguais no
  /// mesmo dia existem: o aviso pergunta, com saída nos dois sentidos.
  static CajuiNotice duplicate(int cents, String place) => CajuiNotice(
    what: 'Já existe um lançamento de ${_brl(cents)} em $place, hoje.',
    meaning: _twice,
    primaryAction: _same,
    secondaryAction: _another,
  );

  /// A notificação do banco já lançou este Pix (RN-1076).
  static CajuiNotice twin(int cents, String name, String category) =>
      CajuiNotice(
        what:
            'A notificação do banco já lançou ${_brl(cents)}: $name, ontem, '
            'em $category.',
        meaning: _twice,
        primaryAction: _same,
        secondaryAction: _another,
      );

  /// O Pix foi para alguém da casa (RN-1074): dinheiro mudando de conta
  /// dentro da casa não é gasto.
  static CajuiNotice household(int cents, String name) => CajuiNotice(
    what:
        '${_brl(cents)} para $name parece transferência entre contas da '
        'casa.',
    meaning: 'Dinheiro mudando de conta dentro da casa não é gasto.',
    intent: CajuiNoticeIntent.info,
    primaryAction: const CajuiNoticeAction(
      label: 'Não lançar',
      onPressed: _nothing,
    ),
  );

  /// O comprovante de outro mês entra naquele mês: sem dizer isso, quem
  /// olha o mês de agora acha que não lançou.
  static CajuiNotice otherMonth(int day, String month) => CajuiNotice(
    what: 'A data do comprovante é no dia $day de $month.',
    meaning:
        'O lançamento entra em $month, e não no mês de agora. Se a data '
        'estiver errada, troque no campo da data.',
    intent: CajuiNoticeIntent.info,
  );
}
