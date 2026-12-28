import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/app/app_tool_catalog.dart';
import 'package:server/src/assistant/coach_tool_catalog.dart';
import 'package:server/src/assistant/engine/complex_ask.dart';

/// Qual modelo responde a uma pergunta, do começo ao fim dela (RN-1209 a
/// RN-1211).
///
/// Nos modos fixos, é um só. No Inteligente começa pelo que a pergunta pede
/// e, estando no rápido, passa para o mais capaz quando aparece um motivo. A
/// volta só existe quando o mais capaz não atende ([fallsBack]).
final class EngineChoice {
  /// Escolhe para [question]; sem [mode], o app ainda não tem a escolha, e
  /// fica o de sempre: o rápido na voz, o mais capaz na escrita. [previous] é a pergunta de antes, e [isVoice]
  /// diz se ela veio da conversa por voz.
  factory of(
    JujuMode? mode, {
    required bool isVoice,
    required String question,
    String? previous,
  }) => EngineChoice._(mode, isVoice, switch (mode) {
    null => isVoice ? JujuEngine.flash : JujuEngine.pro,
    JujuMode.flash => JujuEngine.flash,
    JujuMode.pro => JujuEngine.pro,
    JujuMode.smart =>
      ComplexAsk.isIn(question, previous: previous)
          ? JujuEngine.pro
          : JujuEngine.flash,
  });

  new _(this.mode, this.isVoice, this._engine);

  /// O modo que a pessoa escolheu, se o app dela já tem a escolha.
  final JujuMode? mode;

  /// Se a resposta vai ser falada.
  final bool isVoice;

  JujuEngine _engine;
  JujuEngine? _wrote;
  int _refusals = 0;
  bool _isStuck = false;

  /// Se a próxima chamada vai para o modelo rápido.
  bool get isQuick => _engine == JujuEngine.flash;

  /// Se ainda dá para passar para o mais capaz.
  bool get canRise => mode == JujuMode.smart && isQuick && !_isStuck;

  /// Quem escreveu, para a tela contar; só no Inteligente, em que a pessoa
  /// não escolheu, e só quando foi mesmo um modelo.
  JujuEngine? get told => mode == JujuMode.smart ? _wrote : null;

  /// O pedido de trocar, que a própria Juju faz quando percebe que a pergunta
  /// é maior do que parecia.
  static const think = ChatTool(
    name: 'pensar_melhor',
    description:
        'Passa a pergunta para o seu modelo mais capaz, que recebe a mesma '
        'conversa e responde no seu lugar. Use, antes de qualquer outra '
        'ferramenta, quando ela pedir julgamento: conselho, comparação de '
        'caminhos, plano, causa de um problema ou várias contas ligadas. Use '
        'também para configurar: cadastrar ou mudar cartão, dívida, conta '
        'fixa, meta ou ajuste do app. Não use para lançar, pagar nem dizer '
        'um número que já está no resumo.',
    parameters: {'type': 'object', 'properties': <String, Object?>{}},
  );

  /// As ferramentas cujo resultado ainda precisa ser interpretado. Pedir é
  /// fácil; ler os números e aconselhar é o que o mais capaz faz melhor.
  static const Set<String> _heavy = {
    CoachToolCatalog.report,
    CoachToolCatalog.canBuy,
    AppToolCatalog.buildReport,
  };

  /// Quantas recusas de ferramenta mostram que o rápido se enrolou. Uma só é
  /// comum e muitas vezes certa, como a do lançamento repetido.
  static const _maxRefusals = 2;

  /// [tools] com o pedido de trocar, quando ele cabe. Vai no fim, para o
  /// começo da lista continuar igual e aproveitar o cache do provedor.
  List<ChatTool> offering(List<ChatTool> tools) =>
      canRise && tools.isNotEmpty ? [...tools, think] : tools;

  /// Se [reply] pede a troca. Trocando, ela é descartada inteira: nada dela
  /// foi feito, e o mais capaz recebe a conversa como estava.
  bool risesWith(ChatReply reply) {
    if (!reply.toolCalls.any((call) => call.name == think.name)) return false;
    return rise();
  }

  /// A ferramenta de [call] foi atendida, ou recusada em [refused].
  void ran(ToolCall call, {required bool refused}) {
    if (refused) _refusals++;
    if (_heavy.contains(call.name) || _refusals >= _maxRefusals) rise();
  }

  /// Passa para o mais capaz, se o modo deixa. Diz se passou.
  bool rise() {
    if (!canRise) return false;
    _engine = JujuEngine.pro;
    return true;
  }

  /// O mais capaz não atendeu: volta para o rápido, e fica nele até o fim da
  /// pergunta. Diz se voltou; nos modos fixos, vale o que a pessoa escolheu.
  bool fallsBack() {
    if (mode != JujuMode.smart || isQuick) return false;
    _engine = JujuEngine.flash;
    return _isStuck = true;
  }

  /// [reply] chegou, pedida ao modelo em uso.
  void replied(ChatReply reply) {
    if (reply.model != null) _wrote = _engine;
  }
}
