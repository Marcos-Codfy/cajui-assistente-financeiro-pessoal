import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/income_service.dart';
import 'package:cajui/src/features/budget/presentation/income/income_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

enum _Phase { editing, saving, saved }

/// O ViewModel de registrar uma renda recebida (ADR-002): o salário, o
/// crédito do vale, uma entrada avulsa.
///
/// Recebimento **não é lançamento** (RN-132): não tem categoria e nunca se
/// compensa com um gasto. E as duas moedas ficam separadas desde aqui — a
/// primeira escolha da tela é em qual delas o valor entrou (RN-111).
class IncomeViewModel extends Notifier<IncomeState> {
  /// Cria o ViewModel com a moeda [_tender] já marcada.
  new(this._tender);

  // As escolhas ficam fora do estado porque o plano e o dia podem mudar com
  // a tela aberta — e a própria gravação muda o livro —, e o `build` refeito
  // não pode esquecer o que a pessoa já escolheu.
  Tender _tender;
  int _cents = 0;
  LocalDate? _receivedOn;
  // Começa em "dinheiro extra": a tela abre pelo botão do extra, e o
  // salário é um toque. Começar num salário trocava o esperado dele pelo
  // extra, e o que entra no mês caía em vez de subir (RN-1006).
  String? _salaryId;

  /// Se o extra é o saldo que já estava na conta, e não renda nova: conta
  /// igual no mês, com outro nome (16/10/2026).
  bool _balance = false;
  _Phase _phase = _Phase.editing;

  @override
  IncomeState build() => _compose((
    tender: _tender,
    cents: _cents,
    salaryId: _salaryId,
    balance: _balance,
    receivedOn: _receivedOn ??= ref.read(clockProvider).today(),
    today: ref.watch(todayProvider),
    salaries: ref.watch(financesProvider)?.plan.salaries ?? const [],
    twin: _twin(_receivedOn!),
  ));

  /// O recebimento de mesmo valor já registrado por perto (BL-120): o
  /// salário que entrou pelo extrato e agora é digitado contaria duas vezes.
  /// A tela avisa; quem decide é a pessoa.
  /// Depois de gravar, o parecido seria o próprio recebimento.
  IncomeReceipt? _twin(LocalDate on) => _cents == 0 || _phase != _Phase.editing
      ? null
      : PossibleDuplicate.receivedNear(
          ref.read(ledgerProvider).value?.receipts ?? const [],
          amount: Money.fromCents(_cents),
          receivedOn: on,
          tender: _tender,
        );

  IncomeState _compose(IncomeForm form) => switch (_phase) {
    _Phase.editing => IncomeEditing(form),
    _Phase.saving => IncomeSaving(form),
    _Phase.saved => IncomeSaved(form),
  };

  /// Troca as escolhas, se a tela ainda aceita mudança.
  void _edit(void Function() change) {
    if (_phase != _Phase.editing) return;
    change();
    final form = state.form;
    state = _compose((
      tender: _tender,
      cents: _cents,
      salaryId: _salaryId,
      balance: _balance,
      receivedOn: _receivedOn ?? form.receivedOn,
      today: form.today,
      salaries: form.salaries,
      twin: _twin(_receivedOn ?? form.receivedOn),
    ));
  }

  /// Em qual moeda o valor entrou (RN-111).
  void chooseTender(Tender tender) => _edit(() => _tender = tender);

  /// O valor digitado mudou.
  void changeAmount(int cents) => _edit(() => _cents = cents);

  /// O salário de [salaryId] troca o valor esperado pelo recebido neste mês
  /// (RN-131).
  void chooseSalary(String salaryId) => _edit(() => _salaryId = salaryId);

  /// A entrada avulsa — o extra do mês, ou o saldo que já estava na conta
  /// ([balance]) —, que conta só agora e nunca é projetada para os meses
  /// seguintes (RN-133).
  void chooseOneOff({required bool balance}) => _edit(() {
    _salaryId = null;
    _balance = balance;
  });

  /// O dia em que o valor entrou.
  void chooseDay(LocalDate day) => _edit(() => _receivedOn = day);

  /// Registra o recebimento. [note] é o que a pessoa escreveu no "O que
  /// foi", que só vale para o extra em dinheiro.
  Future<void> save({required String note}) async {
    if (_phase != _Phase.editing || !state.canSave) return;
    final form = state.form;
    _phase = _Phase.saving;
    state = IncomeSaving(form);
    await ref
        .read(incomeServiceProvider)
        .receiveIncome(
          tender: form.tender,
          amount: Money.fromCents(form.cents),
          receivedOn: form.receivedOn,
          salaryId: form.salaryId,
          note: _noteFor(form, note),
        );
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    _phase = _Phase.saved;
    state = IncomeSaved(state.form);
  }

  /// O nome da entrada avulsa: o saldo tem o dele; o extra, o que a pessoa
  /// escrever. Salário e vale não levam nome.
  static String? _noteFor(IncomeForm form, String note) {
    if (form.salaryId != null || form.tender != Tender.cash) return null;
    return form.balance ? 'Saldo da conta' : note;
  }
}

/// O ViewModel do recebimento, pela moeda marcada ao abrir. Descartado ao
/// fechar a tela: cada abertura começa do zero.
final NotifierProviderFamily<IncomeViewModel, IncomeState, Tender>
incomeViewModelProvider = NotifierProvider.autoDispose.family(
  IncomeViewModel.new,
);
