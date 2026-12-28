import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/coach/coach_blocks.dart';
import 'package:gallery/src/pages/screens/home/home_actions.dart';
import 'package:gallery/src/pages/screens/home/home_links.dart';
import 'package:gallery/src/pages/screens/home/home_money.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/home/home_setup_card.dart';
import 'package:gallery/src/pages/screens/home/home_sync_line.dart';
import 'package:gallery/src/pages/screens/shared/app_tabs.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_tools.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/shared/sheet_over.dart';

/// O Painel, em todos os estados que o app tem, montado como o app o monta:
/// o esqueleto de tela do design system com a rolagem em profundidade e a
/// entrada cinematográfica ligadas.
///
/// O Painel do app não tem tela de erro: sem servidor, os números guardados
/// continuam à vista e só a linha de sincronização avisa. Por isso aqui não
/// entram os estados comuns de erro e sem rede das outras telas.
class HomePage extends StatelessWidget {
  /// Cria a página do Painel, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu da gallery.
  static const title = 'Painel';

  /// O papel da tela no app.
  static const lead =
      'O dinheiro de relance e as portas para o resto do app. Responde '
      'primeiro o saldo, depois o que falta pagar, com a próxima conta logo '
      'abaixo. Os avisos ficam no sino do alto, que só aparece quando há o '
      'que fazer.';

  /// O nome da aba no app, que vira título quando ainda não há mês a
  /// mostrar: carregando, ou a web antes de chegar qualquer lançamento.
  static const _tab = 'Painel';

  static const _month = 'Outubro';

  @override
  Widget build(BuildContext context) {
    return ScreenStatePage(
      title: title,
      lead: lead,
      variants: variants(),
      initialIndex: initialIndex,
    );
  }

  /// Os estados, na ordem do seletor. Ficam fora do `build` para que a
  /// vitrine de estados mostre exatamente os mesmos, lado a lado.
  static List<ScreenVariant> variants() => AppTabs.wrap([
    _ready(
      'Com dados',
      'Outubro andando. O saldo vem na frente do carrossel; arraste de '
          'lado para o que falta pagar, os gastos do mês e o vale.',
      HomeNumbers.closing,
    ),
    _party(),
    _loading(),
    _offline(),
    _firstUse(),
    _notInformed(),
    _negative(),
    _toReview(),
    _nextStep(),
    _readOnly(),
    _webEmpty(),
  ], selected: AppTabs.panel);

  static ScreenVariant _party() => _ready(
    'Tudo pago, primeira vez',
    'Na primeira vez em que todas as contas do mês estão pagas, o cartão '
        'faz festa ao aparecer. Ela roda uma vez por mês.',
    HomeNumbers.allPaid,
    page: 1,
    nextBill: false,
    moving: true,
  );

  /// Carregando: o esqueleto tem a forma do carrossel e da grade que vêm.
  static ScreenVariant _loading() => ScreenVariant(
    label: 'Carregando',
    note: 'Esqueleto com a forma do conteúdo. Nada de tela em branco.',
    builder: (_) => const CajuiScreen(
      title: _tab,
      children: [
        CajuiSkeleton(height: 148),
        SizedBox(height: CajuiSpacing.lg),
        CajuiSkeleton(height: 112),
      ],
    ),
  );

  static ScreenVariant _offline() => _ready(
    'Sem rede',
    'Classe rede. No Painel, ficar sem rede não é erro: os números '
        'guardados continuam à vista, e só a linha do alto diz de quando '
        'são e que o que for lançado sobe depois.',
    HomeNumbers.closing,
    failing: true,
  );

  /// O Painel com os números [pages] no carrossel, nomeados por [labels].
  /// [page] é a página que abre à vista.
  static ScreenVariant _ready(
    String label,
    String note,
    List<Widget> Function(int justPaid) pages, {
    List<String> labels = HomeNumbers.sheetLabels,
    Widget? notice,
    List<Widget>? links,
    int page = 0,
    bool nextBill = true,
    bool failing = false,
    bool readOnly = false,
    bool moving = false,
  }) => ScreenVariant(
    label: label,
    note: note,
    moving: moving,
    builder: (_) => _screen(readOnly: readOnly, notice: notice, [
      if (!readOnly) HomeSyncLine(failing: failing),
      HomeMoney(
        pages: pages,
        labels: labels,
        initialPage: page,
        nextBill: nextBill,
        readOnly: readOnly,
      ),
      ...(links ?? HomeLinks.of()),
    ]),
  );

  /// A tela, na ordem do app: a linha de sincronização, o carrossel, a
  /// próxima conta, os primeiros passos e as portas. O aviso fica atrás do
  /// sino, e o painel dele já aparece aberto.
  static Widget _screen(
    List<Widget> children, {
    required bool readOnly,
    Widget? notice,
  }) {
    Widget screen([VoidCallback? show]) => CajuiScreen(
      title: _month,
      trailing: ScreenTools(
        readOnly: readOnly,
        settings: true,
        notices: notice == null ? 0 : 1,
        onNotices: show,
      ),
      footer: readOnly ? null : const HomeActions(),
      depth: true,
      cinematic: true,
      replayKey: _month,
      children: children,
    );
    if (notice == null) return screen();
    return SheetOver(screen: screen, sheet: (_) => _notices(notice));
  }

  static Widget _notices(Widget notice) => CajuiSheet(
    title: 'Avisos',
    children: [
      notice,
      const SizedBox(height: CajuiSpacing.lg),
    ],
  );

  static ScreenVariant _firstUse() => _ready(
    'Primeiro uso',
    'RN-1050: cadastrar as contas não é obrigatório. Sem elas, o número é '
        'só o saldo que a pessoa informou do banco. Os primeiros passos '
        'levam ao que falta configurar, e "Agora não" os dispensa.',
    HomeNumbers.noPlan,
    labels: HomeNumbers.noPlanLabels,
    nextBill: false,
    links: [
      const HomeSetupCard(),
      ...HomeLinks.of(entries: 3, voucher: false, debts: false),
    ],
  );

  static ScreenVariant _notInformed() => _ready(
    'Sem o saldo do banco',
    'RN-1131: antes de a pessoa informar o saldo do banco, o número é só o '
        'que entrou menos o que saiu no mês, e não brilha.',
    HomeNumbers.notInformed,
  );

  static ScreenVariant _negative() => _ready(
    'Saldo negativo',
    'RN-1060: no mês em que saiu mais do que entrou, o saldo muda de nome e '
        'de cor, sem brilho e sem alarme.',
    HomeNumbers.negative,
  );

  static ScreenVariant _toReview() => _ready(
    'Para conferir',
    'Comprovantes recebidos e ainda não confirmados: só entram nos números '
        'depois da conferência. O sino do alto diz quantos avisos há e abre '
        'o painel, sem empurrar o saldo.',
    HomeNumbers.closing,
    notice: CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: '2 comprovantes esperando conferência.',
      meaning: 'Só entra nos números depois que você confirmar.',
      primaryAction: CajuiNoticeAction(
        label: 'Conferir agora',
        onPressed: () {},
      ),
    ),
  );

  static ScreenVariant _nextStep() => _ready(
    'Próxima atitude',
    'RN-1151: uma só, a que mais importa hoje, com o motivo e o botão que '
        'leva até ela, no painel do sino. Sem nada para fazer, o sino some.',
    HomeNumbers.closing,
    notice: CoachBlocks.nextStep(),
  );

  static ScreenVariant _readOnly() => _ready(
    'Consulta pela web',
    'ADR-013: no computador o Painel é só leitura. Sem câmera, sem galeria, '
        'sem "Gastei" e "Recebi" e sem a linha de sincronização: lançar é '
        'no celular.',
    HomeNumbers.closing,
    readOnly: true,
  );

  static ScreenVariant _webEmpty() => ScreenVariant(
    label: 'Consulta pela web, sem dados',
    note:
        'ADR-020: o celular manda os lançamentos sozinho. Se ainda não '
        'chegou nada, a web diz isso e oferece reler o servidor.',
    builder: (_) => CajuiScreen(
      title: _tab,
      trailing: const ScreenTools(readOnly: true, settings: true),
      children: [
        CajuiEmptyState(
          illustration: const CajuiHeroFruit(),
          title: 'Ainda não chegou nada deste mês',
          message:
              'O celular manda os lançamentos sozinho assim que você lança. '
              'Se acabou de lançar, atualize.',
          action: CajuiNoticeAction(label: 'Atualizar', onPressed: () {}),
        ),
      ],
    ),
  );
}
