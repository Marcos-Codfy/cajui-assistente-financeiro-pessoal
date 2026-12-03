import 'package:cajui/src/features/settings/presentation/help/help_state.dart';
import 'package:cajui/src/features/settings/presentation/help/widgets/help_topics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da ajuda (ADR-002). A tela é texto fixo, mas o conteúdo
/// chega por aqui como em qualquer outra: quando um assunto passar a
/// depender do livro, só este arquivo muda.
class HelpViewModel extends Notifier<HelpState> {
  @override
  HelpState build() => const HelpReady(
    intro:
        'O que é cada número do app. Os valores dos exemplos são '
        'inventados.',
    topics: helpTopics,
  );
}

/// O ViewModel da ajuda. Descartado ao fechar a tela.
final NotifierProvider<HelpViewModel, HelpState> helpViewModelProvider =
    NotifierProvider.autoDispose(HelpViewModel.new);
