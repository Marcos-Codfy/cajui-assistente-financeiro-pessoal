import 'package:cajui/src/features/budget/presentation/amount/amount_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// O ViewModel da tela de um valor só (ADR-002).
///
/// Guarda o valor digitado, que a tela devolve a quem a abriu. Não grava
/// nada: quem pediu o valor decide o que fazer com ele.
class AmountViewModel extends Notifier<AmountState> {
  /// Cria o ViewModel partindo de [_initialCents], o valor já cadastrado.
  new(this._initialCents);

  final int _initialCents;

  @override
  AmountState build() => AmountEditing(_initialCents);

  /// O campo mudou para [cents]. Valor negativo não existe aqui: o campo de
  /// dinheiro não o produz, e a trava garante que a tela nunca o devolva.
  void change(int cents) => state = AmountEditing(cents < 0 ? 0 : cents);
}

/// O ViewModel da tela de valor, por valor inicial. Descartado ao fechar a
/// tela: cada abertura parte do valor cadastrado.
final NotifierProviderFamily<AmountViewModel, AmountState, int>
amountViewModelProvider = NotifierProvider.autoDispose.family(
  AmountViewModel.new,
);
