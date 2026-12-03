import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/bill_line_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a tela de uma linha entrega para gravar: o que a pessoa preencheu,
/// sem conta nenhuma. `id` é o da linha que está sendo mudada; `null` cria
/// uma nova. `dueDay` é o vencimento que a linha já tinha: esta tela não o
/// pergunta, mas também não pode apagá-lo.
typedef BillLineDraft = ({
  String? id,
  String name,
  int cents,
  LineGroup group,
  String categoryId,
  String? methodId,
  String note,
  int? dueDay,
});

enum _Phase { editing, saving, saved }

/// O ViewModel de uma linha de "Minhas contas" (ADR-002).
///
/// Entrega as categorias e as formas de pagamento do livro, e cuida de
/// **gravar** e de **tirar** a linha do plano. Quem confere a linha é o
/// domínio (`BudgetLine.create`); a tela só desenha os campos.
class BillLineViewModel extends Notifier<BillLineState> {
  // Fica fora do estado porque o livro muda no meio da gravação — a própria
  // linha muda o plano —, e o `build` refeito não pode esquecer em que
  // passo a tela está.
  _Phase _phase = _Phase.editing;

  @override
  BillLineState build() {
    final book = ref.watch(ledgerProvider).value;
    return _of(
      _phase,
      book?.categories ?? const <Category>[],
      book?.methods ?? const <PaymentMethod>[],
    );
  }

  static BillLineState _of(
    _Phase phase,
    List<Category> categories,
    List<PaymentMethod> methods,
  ) => switch (phase) {
    _Phase.editing => BillLineEditing(categories: categories, methods: methods),
    _Phase.saving => BillLineSaving(categories: categories, methods: methods),
    _Phase.saved => BillLineSaved(categories: categories, methods: methods),
  };

  /// Salva a linha de [draft] no plano em vigor. Linha que o domínio recusa
  /// não grava nada, e a tela continua aberta.
  Future<void> save(BillLineDraft draft) async {
    if (_phase != _Phase.editing) return;
    final line = BudgetLine.create(
      id: draft.id ?? ref.read(newIdProvider)(),
      name: draft.name,
      amount: Money.fromCents(draft.cents),
      group: draft.group,
      categoryId: draft.categoryId,
      paymentMethodId: draft.methodId,
      note: draft.note,
      dueDay: draft.dueDay,
    ).valueOrNull;
    if (line == null) return;
    await _change((plan) => plan.withLine(line));
  }

  /// Tira a linha [id] do plano.
  Future<void> delete(String id) async {
    if (_phase != _Phase.editing) return;
    await _change((plan) => plan.withoutLine(id));
  }

  Future<void> _change(BudgetPlan Function(BudgetPlan plan) edit) async {
    _move(_Phase.saving);
    await ref.read(planServiceProvider).change(edit);
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    _move(_Phase.saved);
  }

  void _move(_Phase phase) {
    _phase = phase;
    state = _of(phase, state.categories, state.methods);
  }
}

/// O ViewModel da linha. Descartado ao fechar a tela.
final NotifierProvider<BillLineViewModel, BillLineState>
billLineViewModelProvider = NotifierProvider.autoDispose(BillLineViewModel.new);
