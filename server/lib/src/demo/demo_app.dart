import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/assistant/app/app_tool_catalog.dart';
import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/demo_turn.dart';

/// Os pedidos que mexem no app, e não no livro: ver as contas, montar o
/// relatório, mudar um ajuste e abrir uma tela.
///
/// São ordens curtas, com verbo e nome da coisa, e por isso bastam regras. O
/// que não casa aqui segue para o classificador.
abstract final class DemoApp {
  static final _report = RegExp(
    r'\b(?:relatorio|fechamento)\b(?!.*\bfech\w* dia\b)',
  );
  static final _bills = RegExp(
    r'\b(?:o que|quanto)\b.*\bfalta pagar\b'
    r'|\bcontas? (?:em aberto|a pagar|pendentes?|do mes)\b'
    r'|\b(?:mostra|quais)\b.*\bcontas\b(?!.*\bfix)',
  );
  static final _opens = RegExp(
    r'\b(?:abr[ae]|abrir|mostr[ae]|mostrar|lev[ae]|ver|vai|ir)\b',
  );

  /// O nome das telas, da mais específica para a mais ampla.
  static final Map<RegExp, AppScreen> _screens = {
    RegExp(r'\bfatura\b'): AppScreen.statement,
    RegExp(r'\bnotificac'): AppScreen.noticeHealth,
    RegExp(r'\bchave\b'): AppScreen.accessKey,
    RegExp(r'\bvoz\b'): AppScreen.jujuVoice,
    RegExp(r'\bmeses\b'): AppScreen.history,
    RegExp(r'\bminhas contas\b|\bcontas fixas\b'): AppScreen.bills,
    RegExp(r'\blancamentos\b|\bextrato\b'): AppScreen.entries,
    RegExp(r'\bcartoes\b|\bcarteira\b'): AppScreen.cards,
    RegExp(r'\bdividas\b'): AppScreen.debts,
    RegExp(r'\bmetas\b'): AppScreen.goals,
    RegExp(r'\banotac|\bcombinados\b'): AppScreen.notes,
    RegExp(r'\bvale\b'): AppScreen.voucher,
    RegExp(r'\bajustes\b|\bconfigurac'): AppScreen.settings,
    RegExp(r'\bmeu dinheiro\b'): AppScreen.money,
    RegExp(r'\bmeu mes\b'): AppScreen.month,
  };

  static final _on = RegExp(r'\b(?:lig|ativ)\w*\b');
  static final _off = RegExp(
    r'\b(?:deslig|desativ|tir|silenci|par)\w*\b|\bsem\b',
  );

  static final Map<RegExp, AppSetting> _switches = {
    RegExp(r'\bsom\b|\bsons\b'): AppSetting.sounds,
    RegExp(r'\bvibra'): AppSetting.haptics,
    RegExp(r'\blembretes?\b'): AppSetting.reminders,
    RegExp(r'\bvoz alta\b|\b(?:ler|fala\w*) as respostas\b'):
        AppSetting.readsAloud,
  };

  /// O modelo que responde. "Usa o modo pro para mim" não é "modo pro": o
  /// "pro" que troca o modelo fecha a frase ou vem antes de "no chat" e "na
  /// voz".
  static final Map<RegExp, JujuMode> _models = {
    RegExp(r'\b(?:modo|modelo|juju)\b.*\bflash\b|\bmod(?:o|elo) rapido\b'):
        JujuMode.flash,
    RegExp(r'\b(?:modo|modelo|juju)\b.*\bpro(?= n[ao]\b|$)'): JujuMode.pro,
    RegExp(r'\b(?:modo|modelo)\b.*\b(?:inteligente|automatico)\b'):
        JujuMode.smart,
  };
  static final _voice = RegExp(r'\bvoz\b');
  static final _chat = RegExp(r'\bchat\b|\bescrit[ao]\b');

  static final Map<RegExp, (AppSetting, String)> _choices = {
    RegExp(r'\b(?:tema|modo|deixa|coloca|app)\b.*\bescuro\b'): (
      AppSetting.theme,
      'escuro',
    ),
    RegExp(r'\b(?:tema|modo|deixa|coloca|app)\b.*\bclaro\b'): (
      AppSetting.theme,
      'claro',
    ),
    RegExp(r'\borbe\b.*\bvidro\b'): (AppSetting.orb, 'vidro'),
    RegExp(r'\borbe\b.*\bnevoa\b'): (AppSetting.orb, 'nevoa'),
    RegExp(r'\borbe\b.*\b(?:fios|fitas)\b'): (AppSetting.orb, 'fios'),
    RegExp(r'\borbe\b.*\bpolen\b'): (AppSetting.orb, 'polen'),
    RegExp(r'\borbe\b.*\bsempre.viva\b'): (AppSetting.orb, 'sempre_viva'),
  };

  /// Se o app de quem pergunta desenha as peças: só então as ferramentas
  /// vêm.
  static bool isOffered(List<ChatTool> tools) =>
      tools.any((tool) => tool.name == AppToolCatalog.showBills);

  /// A resposta a um pedido desses; nula quando a frase não é um.
  static ChatReply? answer(DemoTurn turn) {
    final words = DemoText.plain(turn.question);
    if (_model(words, turn) ?? _setting(words)
        case (final setting, final value)?) {
      return _call(turn, AppToolCatalog.changeSetting, {
        'ajuste': setting.wire,
        'valor': value,
      });
    }
    if (_report.hasMatch(words)) return _readReport(turn, words);
    if (_bills.hasMatch(words)) {
      return _call(turn, AppToolCatalog.showBills, const {});
    }
    final screen = _screen(words);
    if (screen == null) return null;
    final id = screen == AppScreen.statement
        ? turn.catalog.itemIn(RegistryItem.card, turn.question)
        : null;
    return _call(turn, AppToolCatalog.openScreen, {
      'tela': screen.needsItem && id == null
          ? AppScreen.cards.wire
          : screen.wire,
      'id': ?id,
    });
  }

  /// Sem a pessoa dizer qual conversa, vale a que ela está usando.
  static (AppSetting, String)? _model(String words, DemoTurn turn) {
    for (final MapEntry(:key, :value) in _models.entries) {
      if (!key.hasMatch(words)) continue;
      final voice =
          _voice.hasMatch(words) || turn.isVoice && !_chat.hasMatch(words);
      return (voice ? AppSetting.voiceMode : AppSetting.chatMode, value.wire);
    }
    return null;
  }

  static (AppSetting, String)? _setting(String words) {
    for (final MapEntry(:key, :value) in _choices.entries) {
      if (key.hasMatch(words)) return value;
    }
    for (final MapEntry(:key, :value) in _switches.entries) {
      if (!key.hasMatch(words)) continue;
      if (_off.hasMatch(words)) return (value, AppSetting.off);
      if (_on.hasMatch(words)) return (value, AppSetting.on);
    }
    return null;
  }

  static AppScreen? _screen(String words) {
    if (!_opens.hasMatch(words)) return null;
    for (final MapEntry(:key, :value) in _screens.entries) {
      if (key.hasMatch(words)) return value;
    }
    return null;
  }

  /// O app desenha os números; aqui se escreve a leitura, com os valores que
  /// a ferramenta devolveu.
  static ChatReply _readReport(DemoTurn turn, String words) {
    final numbers = turn.results[AppToolCatalog.buildReport];
    if (numbers == null) {
      return turn.call(AppToolCatalog.buildReport, {
        if (words.contains('mes passado'))
          'mes': '${turn.today.budgetMonth.previous}',
      });
    }
    if (numbers['erro'] case final refused?) {
      return turn.say('Não deu: $refused.');
    }
    final top = (numbers['categorias'] as List?)?.firstOrNull;
    if (top is! Map) return turn.say('Ainda não há gastos neste mês.');
    return turn.say(
      'O que mais pesou foi ${top['categoria']}, com ${top['gasto']}. '
      'No total, foram ${numbers['gasto_em_dinheiro']} de gastos. '
      'Olhar essa categoria primeiro é o que mais ajuda o mês.',
    );
  }

  static ChatReply _call(
    DemoTurn turn,
    String tool,
    Map<String, Object?> arguments,
  ) {
    final refused = turn.results[tool]?['erro'];
    return refused == null
        ? turn.call(tool, arguments)
        : turn.say('Não deu: $refused.');
  }
}
