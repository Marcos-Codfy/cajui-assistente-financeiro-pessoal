import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/app/app_tool_catalog.dart';
import 'package:server/src/assistant/app/app_words.dart';
import 'package:server/src/assistant/coach_queries.dart';
import 'package:server/src/assistant/due_bills_listing.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// Atende as ferramentas que mexem no app. Nada é gravado no livro: a
/// resposta leva a peça, e quem desenha ou executa é o celular (RN-1200).
final class AppTools {
  /// Cria as ferramentas sobre [state] e [clock].
  const new({
    required this.state,
    required this.clock,
    required this.isVoice,
    this.hasModes = false,
  });

  /// A projeção do livro.
  final LedgerState state;

  /// De onde vem o dia de hoje.
  final Clock clock;

  /// Se a pessoa está na conversa por voz: abrir uma tela a tiraria de lá, e
  /// por isso a Juju deixa o botão pronto em vez de abrir.
  final bool isVoice;

  /// Se o app sabe trocar o modo da Juju.
  final bool hasModes;

  /// Atende [call]; nulo quando a ferramenta é de outro.
  Future<ToolOutcome>? run(ToolCall call) {
    final args = call.arguments;
    return switch (call.name) {
      AppToolCatalog.showBills => _now(_bills),
      AppToolCatalog.buildReport => _now(() => _report(args)),
      AppToolCatalog.changeSetting => _now(() => _setting(args)),
      AppToolCatalog.openScreen => _now(() => _screen(args)),
      _ => null,
    };
  }

  /// Assíncrono para a recusa chegar como falha do futuro, no mesmo lugar em
  /// que se esperam as das outras ferramentas.
  static Future<ToolOutcome> _now(ToolOutcome Function() answer) async =>
      answer();

  ToolOutcome _bills() {
    final bills = DueBillsListing.of(state, clock.today());
    if (bills.isEmpty) {
      return const ToolOutcome.shown({
        'contas': <Object?>[],
      }, says: 'Não falta pagar nada este mês.');
    }
    return ToolOutcome.shown(
      const {'mostrado': true},
      piece: const BillsPiece(),
      says: isVoice
          ? _spoken(bills.length)
          : 'Estas são as contas em aberto. Quando pagar uma, toque em '
                'Paguei.',
    );
  }

  /// Quem ouve pode não estar olhando: a voz diz o total. Na conversa escrita
  /// ele fica só no cartão, que baixa a cada pagamento.
  String _spoken(int count) {
    final open = ServerFinances.of(state).moneyOn(clock.today()).toPay;
    final where = count == 1 ? 'em uma conta' : 'em $count contas';
    return 'Falta pagar ${MoneyFormat.brl(open)}, $where. Estão na tela. '
        'Quando pagar uma, toque em Paguei ou me diga.';
  }

  ToolOutcome _report(Map<String, Object?> args) {
    final today = clock.today().budgetMonth;
    final month = ToolArgs.month(args, 'mes') ?? today;
    if (month.compareTo(today) > 0) {
      throw const ToolRefusal('este mês ainda não chegou');
    }
    final numbers = CoachQueries(
      state: state,
      clock: clock,
    ).report({'mes': '$month'});
    return ToolOutcome.shown({
      ...numbers,
      'como_responder':
          'o app já mostra o resumo, os gráficos e os botões. Escreva só a '
          'leitura: o que mais pesou, o que mudou e uma atitude, em até '
          'quatro frases',
    }, piece: ReportPiece(month));
  }

  ToolOutcome _setting(Map<String, Object?> args) {
    final setting = AppSetting.parse(args['ajuste']);
    if (setting == null || setting == AppSetting.mode && !hasModes) {
      throw const ToolRefusal(
        'este ajuste não muda pela conversa: diga à pessoa que ele fica em '
        'Ajustes, ou use abrir_tela',
      );
    }
    final value = ToolArgs.text(args, 'valor');
    if (value == null || !setting.options.contains(value)) {
      throw ToolRefusal('"valor" precisa ser ${setting.options.join(' ou ')}');
    }
    return ToolOutcome.shown(
      {'ajuste': setting.wire, 'valor': value},
      piece: SettingPiece(setting, value),
      says: AppWords.changed(setting, value),
    );
  }

  ToolOutcome _screen(Map<String, Object?> args) {
    final screen = AppScreen.parse(args['tela']);
    if (screen == null) {
      throw ToolRefusal(
        'tela desconhecida; use uma de: '
        '${AppScreen.values.map((each) => each.wire).join(', ')}',
      );
    }
    final item = screen.needsItem
        ? _item(screen, ToolArgs.required(args, 'id'))
        : null;
    final name = AppWords.nameOf(screen, item?.name);
    return ToolOutcome.shown(
      {'tela': screen.wire},
      piece: ScreenPiece(screen, itemId: item?.id),
      says: isVoice ? 'Toque no botão para ver $name.' : 'Abrindo $name.',
    );
  }

  ({String id, String name}) _item(AppScreen screen, String wanted) {
    final finances = ServerFinances.of(state);
    if (screen == AppScreen.statement) {
      final card = ItemFinder(
        finances.money.cards,
        what: 'cartão',
        idOf: (card) => card.id,
        nameOf: (card) => card.name,
      ).find(wanted);
      return (id: card.id, name: card.name);
    }
    final debt = ItemFinder(
      finances.debts,
      what: 'dívida',
      idOf: (debt) => debt.id,
      nameOf: (debt) => debt.creditor,
    ).find(wanted);
    return (id: debt.id, name: debt.creditor);
  }
}
