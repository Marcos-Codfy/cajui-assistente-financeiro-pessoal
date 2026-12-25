import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/local_answer.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que o celular já sabe sem perguntar ao servidor.
class AssistantKnowledge {
  /// Cria a consulta sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem os números.
  final Ref ref;

  /// A resposta que o celular dá sozinho, quando a pergunta é das que ele
  /// sabe (RN-1177).
  AssistantReply? answer(String question) {
    final text = LocalAnswer.of(
      question,
      ref.read(financesProvider),
      ref.read(todayProvider),
    );
    if (text == null) return null;
    return AssistantAnswered(text, pieces: LocalAnswer.piecesFor(question));
  }

  /// Os números do mês como o Início mostra, feitos pelo domínio: vão junto
  /// da pergunta para a Juju não dizer outro saldo (15/10/2026).
  MonthFigures? month() {
    final finances = ref.read(financesProvider);
    if (finances == null) return null;
    return MonthFigures.of(finances, ref.read(todayProvider));
  }
}

/// O que o celular já sabe.
final assistantKnowledgeProvider = Provider<AssistantKnowledge>(
  AssistantKnowledge.new,
);
