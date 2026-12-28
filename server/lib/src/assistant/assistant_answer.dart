import 'package:api_contract/api_contract.dart';
import 'package:meta/meta.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/spoken_gate.dart';

/// A resposta do assistente, como vai para o app: o texto, e o que ele fez
/// no livro enquanto respondia.
///
/// O texto é da IA, e é texto: a tela o mostra puro, sem link e sem
/// formatação (RN-948). O que não cabe — vazio, longo demais — vira a
/// resposta de formato fixo, para a conversa nunca ficar muda.
@immutable
final class AssistantAnswer {
  /// Cria a resposta.
  const new({
    required this.text,
    this.actions = const [],
    this.isFallback = false,
    this.proposals,
    this.pieces = const [],
    this.engine,
  });

  /// A resposta de formato fixo, para quando a IA não conseguiu responder
  /// — o que ela já tiver feito no livro continua feito, e é dito.
  factory fallback({List<AssistantAction> actions = const []}) =>
      AssistantAnswer(
        isFallback: true,
        actions: actions,
        text: actions.isEmpty
            ? 'Não consegui responder agora. Tente de novo em instantes.'
            : 'Fiz o que você pediu, mas não consegui redigir a resposta. '
                  'Confira em Lançamentos.',
      );

  /// A resposta que já foi ouvida em [gate], quando o servidor confirmou o
  /// que gravou e a IA não conseguiu continuar; `null` quando não confirmou.
  static AssistantAnswer? told(
    SpokenGate? gate,
    List<AssistantAction> actions,
  ) => switch (gate?.told) {
    final said? => AssistantAnswer(text: said, actions: actions),
    null => null,
  };

  /// A resposta de quando a IA insistiu em dizer que gravou, e nada foi
  /// gravado (RN-1156): a verdade, e o que fazer.
  static const notSaved = AssistantAnswer(
    isFallback: true,
    text:
        'Não consegui gravar isso, e nada mudou no app. Diga de novo, ou use '
        'os botões do Painel.',
  );

  /// O teto do texto. Resposta de conversa é curta; o que passa disto é
  /// cortado, e não recusado.
  static const maxLength = 1200;

  /// O texto para a tela.
  final String text;

  /// O que o assistente fez no livro nesta resposta.
  final List<AssistantAction> actions;

  /// Se é a resposta de formato fixo.
  final bool isFallback;

  /// As mudanças no cadastro que esperam o sim (RN-1170); `null` quando não
  /// há.
  final ProposalBatch? proposals;

  /// O que o app desenha ou faz junto do texto (RN-1200).
  final List<AnswerPiece> pieces;

  /// Qual modelo a escreveu, quando a escolha foi do servidor (RN-1211).
  final JujuEngine? engine;

  /// A mesma resposta, com as partes dadas trocadas.
  AssistantAnswer copyWith({
    List<AnswerPiece>? pieces,
    ProposalBatch? proposals,
    JujuEngine? engine,
  }) => AssistantAnswer(
    text: text,
    actions: actions,
    isFallback: isFallback,
    proposals: proposals ?? this.proposals,
    pieces: pieces ?? this.pieces,
    engine: engine ?? this.engine,
  );

  /// A resposta a partir de [content], o texto cru da IA, ou `null` quando
  /// não há texto nenhum.
  static AssistantAnswer? fromText(
    String content, {
    List<AssistantAction> actions = const [],
  }) {
    final text = plain(content);
    if (text.isEmpty || isMarkup(text)) return null;
    return AssistantAnswer(
      text: text.length > maxLength ? text.substring(0, maxLength) : text,
      actions: actions,
    );
  }

  /// Se [content] é um pedido de ferramenta que o modelo escreveu como texto,
  /// na língua interna dele, em vez de pedir. Na voz, isso seria lido em voz
  /// alta (achado pela prova da Juju em 23/12/2026).
  static bool isMarkup(String content) => content.contains('\uff5c');

  /// O texto sem as marcas de formatação que o modelo às vezes põe:
  /// negrito, título, código. A tela não as interpreta, e exibi-las seria
  /// mostrar asteriscos.
  static String plain(String content) => content
      .replaceAll(RegExp(r'\*{1,3}'), '')
      .replaceAll(RegExp('`{1,3}'), '')
      .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
      .trim();

  /// A resposta como vai para o app. `sources` e `outOfScope` continuam
  /// no contrato, vazios: o app de ontem os lê sem tropeçar.
  Map<String, Object?> toJson() => {
    'text': text,
    'outOfScope': false,
    'fallback': isFallback,
    'sources': const <Object?>[],
    'actions': [for (final action in actions) action.toJson()],
    'modelo': ?engine?.wire,
    ...?proposals?.toJson(),
    if (pieces.isNotEmpty)
      'pecas': [for (final piece in pieces) piece.toJson()],
  };
}
