import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/home/application/setup_steps.dart';
import 'package:cajui/src/features/ledger/application/sync_status.dart';
import 'package:meta/meta.dart';

/// Os estados do Início. A tela faz `switch` exaustivo sobre eles (ADR-002).
@immutable
sealed class HomeState {
  const new();
}

/// O livro ainda está abrindo.
final class HomeLoading extends HomeState {
  /// Cria o estado de carregamento.
  const new();
}

/// A consulta na web antes de o servidor ter qualquer coisa: o celular ainda
/// não mandou nada.
final class HomeFirstUse extends HomeState {
  /// Cria o estado de consulta vazia.
  const new();
}

/// Há o que mostrar, com ou sem plano.
final class HomeReady extends HomeState {
  /// Cria o estado com a visão [view].
  const new(
    this.view, {
    required this.readOnly,
    this.pendingCaptures = 0,
    this.setupSteps = const [],
    this.sync,
  });

  /// O que o Início mostra.
  final HomeView view;

  /// Consulta pela web: mostra, mas não grava (RN-906).
  final bool readOnly;

  /// Quantos comprovantes esperam conferência.
  final int pendingCaptures;

  /// O que ainda falta configurar — o cartão "Primeiros passos"; vazio
  /// quando está tudo pronto, foi dispensado ou é a consulta pela web.
  final List<SetupStep> setupSteps;

  /// A conversa com o servidor, para o selo do alto, e o instante em que
  /// foi lida; `null` na consulta pela web, que não sincroniza.
  final ({SyncStatus status, DateTime now})? sync;

  /// Quantos avisos o sino guarda.
  int get notices => [
    pendingCaptures > 0,
    !readOnly && view.suggestion != null,
    CoachWords.hasNotice(view.nextStep),
  ].where((waits) => waits).length;
}
