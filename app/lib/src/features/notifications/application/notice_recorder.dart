import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/draft_defaults.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/notifications/application/notice_announcement.dart';
import 'package:cajui/src/features/notifications/application/notice_payment_method.dart';
import 'package:cajui/src/features/notifications/application/notice_words.dart';
import 'package:cajui/src/features/receipts/application/classification_memory.dart';
import 'package:cajui/src/features/receipts/application/receipt_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Decide o que fazer com a movimentação que o banco avisou, e faz: lança
/// sozinho, pede um toque ou deixa quieto (RN-786 a RN-789, RN-1072,
/// RN-1073 e RN-1077).
class NoticeRecorder {
  /// Cria o caso de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o livro, o relógio e o classificador.
  final Ref ref;

  /// Quanto a categoria espera pela IA do servidor. Em segundo plano o
  /// Android não espera para sempre, e o app aberto espera a leitura
  /// terminar: depois disso, valem as regras do aparelho (RN-752).
  static const classifierTimeout = Duration(seconds: 12);

  /// A chave do lançamento nascido da notificação [noticeId]. É a mesma a
  /// cada repetição da notificação: lançar de novo não grava outro fato
  /// (RN-781, RN-789).
  ///
  /// O lançamento que a carteira fez leva a marca `w-`: é por ela que o
  /// aviso do banco da mesma compra, logo depois, sabe que não é uma
  /// segunda compra (auditoria de 06/12).
  static String entryIdOf(String noticeId, {bool wallet = false}) =>
      wallet ? 'notice-w-$noticeId' : 'notice-$noticeId';

  static const _walletPrefix = 'notice-w-';

  /// O que avisar depois de tratar [reading], vinda da notificação
  /// [noticeId]; `null` quando não há o que avisar.
  ///
  /// Dinheiro mudando de conta dentro da casa (RN-1072, RN-1073) não é
  /// gasto nem renda: o que entra de alguém da casa fica quieto — o
  /// celular de quem mandou já avisou —, e o que sai para alguém da casa
  /// avisa sem lançar, com o toque para quem quiser lançar mesmo assim.
  Future<NoticeAnnouncement?> handle(
    String noticeId,
    BankReading reading,
  ) async {
    final book = await ref.read(ledgerProvider.future);
    final withinHouse = book.householdNames.movesWithin(reading);
    if (reading.kind.isIncoming) {
      return withinHouse ? null : NoticeWords.income(noticeId, reading);
    }
    final id = entryIdOf(noticeId, wallet: reading.app.isWallet);
    if (_known(book, id)) return null;
    final twin = NoticeTwin.ofNotice(book.entries, reading);
    if (twin != null) return _repeated(noticeId, reading, twin);
    if (withinHouse) return NoticeWords.ownTransfer(noticeId, reading);
    if (_unknownBoleto(reading)) return NoticeWords.boleto(noticeId, reading);
    final method = NoticePaymentMethod.of(reading, book);
    if (method == null || reading.isInstallment || _cardBill(reading, book)) {
      return _ask(noticeId, reading);
    }
    return await _record(noticeId, reading, book, method);
  }

  /// Pix, transferência ou boleto para o banco de um cartão cadastrado é,
  /// quase sempre, a fatura sendo paga de outro banco ("Pix de R$ 1.234,56
  /// para NU PAGAMENTOS"). A fatura não é despesa (RN-1001): as compras
  /// já contaram. Lançar sozinho contaria o mês em dobro; pede um toque, e
  /// a conferência oferece "é pagamento de fatura".
  static bool _cardBill(BankReading reading, LedgerBook book) {
    final payee = reading.counterpart;
    if (payee == null || !_paysSomeone.contains(reading.kind)) return false;
    return book.activeCards.any(
      (card) => BankApp.values.any(
        (bank) => bank.namesCard(card.name) && bank.namesCard(payee),
      ),
    );
  }

  /// Boleto pago sem favorecido: não dá para saber se é conta ou fatura, e a
  /// fatura não é despesa. Pede um toque, como o Pix para o banco do cartão
  /// (BL-087).
  static bool _unknownBoleto(BankReading reading) =>
      reading.kind == MovementKind.boletoPaid && reading.counterpart == null;

  static const Set<MovementKind> _paysSomeone = {
    MovementKind.pixSent,
    MovementKind.transferSent,
    MovementKind.boletoPaid,
  };

  /// Já lançado, ou lançado e desfeito: desfazer é a palavra final.
  static bool _known(LedgerBook book, String id) =>
      book.entryOf(id) != null || book.cancelledIds.contains(id);

  /// Já está no livro: o mesmo valor no mesmo dia — o comprovante foi
  /// compartilhado também, ou a carteira e o banco avisaram a mesma compra
  /// —, ou o comprovante de ontem com o nome compatível (RN-1077).
  ///
  /// Quando o que já está lá também veio de notificação de banco, pode ser
  /// a segunda compra igual do dia — dois cafés de R$ 8,00 (BL-134). Pular
  /// calado perdia essa compra; agora pede um toque. A carteira fica
  /// quieta dos dois lados: o aviso dela repete o do banco, e o do banco
  /// repete o lançamento que ela fez segundos antes, na compra por
  /// aproximação (auditoria de 06/12).
  static NoticeAnnouncement? _repeated(
    String noticeId,
    BankReading reading,
    Entry twin,
  ) {
    final fromBank =
        twin.origin == EntryOrigin.notification &&
        !twin.id.startsWith(_walletPrefix);
    // Um lançamento feito de outro jeito, com o nome de outro lugar, pode ser
    // outra compra de mesmo valor: sumir calado escondia o gasto.
    final elsewhere = !PlaceWords.mayMatch(twin.description, [
      ?reading.counterpart,
    ]);
    final ask = (fromBank || elsewhere) && !reading.app.isWallet;
    return ask ? NoticeWords.repeated(noticeId, reading) : null;
  }

  /// A carteira não diz o banco do cartão: quando nem os dígitos o
  /// identificam, quem lança é a notificação do próprio banco, que chega
  /// junto. Pedir um toque aqui seria um aviso a mais para cada compra.
  static NoticeAnnouncement? _ask(String noticeId, BankReading reading) =>
      reading.app.isWallet && !reading.isInstallment
      ? null
      : NoticeWords.purchase(noticeId, reading);

  Future<NoticeAnnouncement?> _record(
    String noticeId,
    BankReading reading,
    LedgerBook book,
    PaymentMethod method,
  ) async {
    final category = await _categoryOf(reading, book);
    final result = Entry.create(
      id: entryIdOf(noticeId, wallet: reading.app.isWallet),
      origin: EntryOrigin.notification,
      description:
          MerchantName.pretty(reading.counterpart) ?? reading.kind.label,
      amount: reading.amount,
      occurredOn: reading.occurredOn,
      category: category,
      paymentLines: [method.line(reading.amount)],
      today: ref.read(clockProvider).today(),
    );
    final entry = result.valueOrNull;
    // A regra recusou (data, valor): em vez de sumir com a compra, pede um
    // toque, e a conferência mostra o que falta (auditoria de 06/12).
    if (entry == null) return NoticeWords.purchase(noticeId, reading);
    await ref.read(ledgerProvider.notifier).append(EntryRecorded(entry));
    return NoticeWords.recorded(
      entry,
      kind: reading.kind,
      category: category.name,
      method: method.name,
    );
  }

  /// A categoria pelo mesmo classificador da captura, com as regras que a
  /// pessoa já ensinou. Sem palpite, Outros — e a revisão de domingo traz o
  /// lançamento de volta (RN-870).
  Future<Category> _categoryOf(BankReading reading, LedgerBook book) async {
    final fallback = book.categoryOf(DraftDefaults.fallbackCategoryId);
    if (reading.counterpart == null) return fallback;
    final rules = await ClassificationMemory.of(
      book,
      ref.read(captureShelfProvider),
    );
    final request = ClassificationRequest(
      text: ReceiptText.clean(NoticeWords.receiptText(reading)),
      categories: book.categories,
      today: ref.read(clockProvider).today(),
      learnedRules: rules.shared,
      personalRules: rules.personal,
      categoryByMerchantKind: DefaultCatalog.categoryByMerchantKind,
    );
    final proposal = await _classify(request);
    final id =
        proposal.category.value ?? proposal.category.candidates.firstOrNull;
    return book.categories.where((it) => it.id == id).firstOrNull ?? fallback;
  }

  Future<EntryProposal> _classify(ClassificationRequest request) async {
    const rules = RuleBasedClassifier();
    try {
      return await ref
          .read(receiptClassifierProvider)
          .classify(request)
          .timeout(classifierTimeout, onTimeout: () => rules.classify(request));
    } on Exception {
      return await rules.classify(request);
    }
  }
}
