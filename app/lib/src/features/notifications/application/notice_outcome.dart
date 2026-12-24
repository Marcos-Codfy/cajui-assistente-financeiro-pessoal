import 'package:cajui/src/features/notifications/application/notice_announcement.dart';

/// Os desfechos de um aviso de banco que o diário da leitura guarda
/// (BL-134), e como a tela "Leitura das notificações" os diz.
///
/// São os mesmos códigos que o lado nativo escreve: `queued`, `connected`
/// e os outros nascem lá; os de decisão nascem aqui.
abstract final class NoticeOutcome {
  /// Lançado sozinho.
  static const recorded = 'recorded';

  /// Pediu um toque.
  static const asked = 'asked';

  /// Lido e deixado quieto: já estava no livro, veio da carteira sem dizer o
  /// cartão, ou é dinheiro entre contas da casa.
  static const quiet = 'quiet';

  /// Não era compra, Pix nem pagamento.
  static const notAMovement = 'not-movement';

  /// Deu erro ao tratar.
  static const failed = 'failed';

  /// O código do que o recorder respondeu.
  static String of(NoticeAnnouncement? said) => switch (said) {
    RecordedAnnouncement() => recorded,
    AskAnnouncement() => asked,
    null => quiet,
  };

  /// A frase de cada código, para a tela.
  static String describe(String code) => switch (code) {
    'queued' => 'Aviso recebido',
    recorded => 'Lançado',
    asked => 'Pediu um toque',
    quiet => 'Lido, sem lançar',
    notAMovement => 'Não era compra nem Pix',
    failed => 'Não deu para ler',
    'connected' => 'Leitura ligada',
    'disconnected' => 'O sistema desligou a leitura',
    'silent' => 'A leitura parou sem avisar',
    'restored' => 'Leitura refeita depois de uma falha',
    'rebind' => 'Pedi para religar',
    'rebind-failed' => 'O sistema não religou',
    _ => code,
  };
}
