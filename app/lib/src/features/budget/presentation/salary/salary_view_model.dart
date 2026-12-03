import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/budget/presentation/salary/salary_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a tela do salário entrega para gravar: o que a pessoa preencheu.
/// `id` é o do salário que está sendo mudado; `null` cria um novo.
typedef SalaryDraft = ({String? id, String name, int cents, int payDay});

/// O ViewModel do salário de uma pessoa da casa (ADR-002, regra 4 da
/// planilha).
///
/// Cuida de **gravar** e de **tirar** o salário do plano, e de escolher o
/// identificador do salário novo. A tela só desenha os campos.
class SalaryViewModel extends Notifier<SalaryState> {
  @override
  SalaryState build() => const SalaryEditing();

  /// Salva o salário de [draft] no plano em vigor.
  Future<void> save(SalaryDraft draft) async {
    if (state is! SalaryEditing) return;
    state = const SalarySaving();
    final book = await ref.read(ledgerProvider.future);
    if (!ref.mounted) return;
    final salary = IncomeSource(
      id: draft.id ?? _newId(BookFinances.of(book).plans),
      name: draft.name.trim(),
      tender: Tender.cash,
      expectedAmount: Money.fromCents(draft.cents),
      expectedDay: draft.payDay,
    );
    await _change((plan) => plan.withSalary(salary));
  }

  /// Tira o salário [id] do plano.
  Future<void> remove(String id) async {
    if (state is! SalaryEditing) return;
    state = const SalarySaving();
    await _change((plan) => plan.withoutSalary(id));
  }

  Future<void> _change(BudgetPlan Function(BudgetPlan plan) edit) async {
    await ref.read(planServiceProvider).change(edit);
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    state = const SalarySaved();
  }

  /// O identificador do salário novo. O primeiro de quem nunca teve renda
  /// no plano herda o do app antigo, que gravava todo salário recebido com
  /// ele (RN-131). Se esse salário já existiu — a "Renda" do plano antigo,
  /// que a pessoa tirou —, o novo nasce com outro: herdar faria o recebido
  /// de antes valer como salário de outra pessoa.
  String _newId(List<BudgetPlan> plans) {
    final used = plans.any(
      (plan) => plan.salaries.any((s) => s.id == BudgetPlan.firstSalaryId),
    );
    return used ? ref.read(newIdProvider)() : BudgetPlan.firstSalaryId;
  }
}

/// O ViewModel do salário. Descartado ao fechar a tela.
final NotifierProvider<SalaryViewModel, SalaryState> salaryViewModelProvider =
    NotifierProvider.autoDispose(SalaryViewModel.new);
