import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/settings/application/household_names_service.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel dos nomes da casa (ADR-002, RN-1070).
///
/// Junta a lista do livro com o que está no campo e pergunta ao domínio se
/// o nome pode entrar e o que dizer no apoio. Incluir e tirar vão pelo caso
/// de uso, que grava a lista inteira como um fato novo.
class HouseholdNamesViewModel extends Notifier<HouseholdNamesState> {
  @override
  HouseholdNamesState build() {
    // O livro muda por baixo — o outro aparelho incluiu um nome —, e o que
    // a pessoa já digitou não pode sumir por isso.
    final typed = switch (stateOrNull) {
      HouseholdNamesEditing(:final typed) => typed,
      _ => '',
    };
    return _editing(typed, watch: true);
  }

  /// O estado para [typed]. Em `build` o livro e o plano são observados;
  /// num toque, só lidos — observar fora de `build` não vale.
  HouseholdNamesEditing _editing(String typed, {bool watch = false}) {
    final book = watch ? ref.watch(ledgerProvider) : ref.read(ledgerProvider);
    final finances = watch
        ? ref.watch(financesProvider)
        : ref.read(financesProvider);
    final names = book.value?.householdNames ?? HouseholdNames.empty;
    final salaries = finances?.plan.salaries ?? const [];
    return HouseholdNamesEditing(
      names: names.names,
      suggestions: names.suggestedBy(salaries.map((salary) => salary.name)),
      typed: typed,
      canAdd: names.canAdd(typed),
      helper: _helper(names, typed),
      maxLength: HouseholdNames.maxLength,
    );
  }

  /// O apoio do campo diz por que "Incluir" está apagado, quando está: a
  /// lista cheia, ou o nome que já está nela com outra grafia.
  static String _helper(HouseholdNames names, String typed) {
    if (names.names.length >= HouseholdNames.maxNames) {
      return 'Cabem ${HouseholdNames.maxNames} nomes. Tire um para incluir '
          'outro.';
    }
    final known = HouseholdNames.accepts(typed) ? names.whoIs(typed) : null;
    return known == null
        ? 'Nome e sobrenome. O banco abrevia e corta, e o Cajui entende.'
        : 'Já está na lista, como $known.';
  }

  /// A pessoa digitou no campo.
  void type(String text) => state = _editing(text);

  /// O primeiro nome que o salário sugere vai para o campo, com um espaço
  /// no fim: falta o sobrenome, como o banco escreve. Devolve o texto, para
  /// a tela pôr no campo com o cursor no fim.
  String suggest(String firstName) {
    final text = '$firstName ';
    type(text);
    return text;
  }

  /// Inclui o que está no campo. O campo esvazia antes de gravar: um
  /// segundo toque em "Incluir" já encontra o campo vazio e não grava nada.
  Future<void> add() async {
    final current = state;
    if (current is! HouseholdNamesEditing || !current.canAdd) return;
    state = _editing('');
    await ref.read(householdNamesServiceProvider).add(current.typed);
  }

  /// Tira [name] da lista.
  Future<void> remove(String name) =>
      ref.read(householdNamesServiceProvider).remove(name);
}

/// O ViewModel dos nomes da casa. Descartado ao fechar a tela: cada
/// abertura começa com o campo vazio.
final NotifierProvider<HouseholdNamesViewModel, HouseholdNamesState>
householdNamesViewModelProvider = NotifierProvider.autoDispose(
  HouseholdNamesViewModel.new,
);
