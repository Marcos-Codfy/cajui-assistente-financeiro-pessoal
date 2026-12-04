import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/home/home_actions.dart';
import 'package:gallery/src/pages/screens/home/home_links.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/home/home_setup_card.dart';
import 'package:gallery/src/pages/screens/home/home_sync_line.dart';
import 'package:gallery/src/pages/screens/shared/app_tabs.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_tools.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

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
      'O mês da planilha de relance e as portas para o resto do app. '
      'Responde primeiro se o mês fecha — a sobra, ou quanto falta —, '
      'com um aviso por vez, e só quando há o que fazer.';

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
      'Outubro andando. A sobra vem na frente do carrossel; arraste de '
          'lado para a renda, os gastos e o vale alimentação.',
      HomeNumbers.closing(),
    ),
    _party(),
    _loading(),
    _offline(),
    _firstUse(),
    _noIncome(),
    _short(),
    _toReview(),
    _readOnly(),
    _webEmpty(),
  ], selected: AppTabs.panel);

  static ScreenVariant _party() => _ready(
    'Mês no verde, primeira vez',
    'Na primeira vez em que o mês fecha, a sobra faz festa ao aparecer; nas '
        'outras, só o brilho calmo. A festa roda uma vez, ao abrir.',
    HomeNumbers.closing(party: true),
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
    HomeNumbers.closing(),
    failing: true,
  );

  /// O Painel com os números [pages] no carrossel, nomeados por [labels],
  /// [notice] acima deles e as portas embaixo — na ordem do app: a linha
  /// de sincronização, o aviso, o carrossel, os primeiros passos e as
  /// portas.
  static ScreenVariant _ready(
    String label,
    String note,
    List<Widget> pages, {
    List<String> labels = HomeNumbers.sheetLabels,
    Widget? notice,
    List<Widget>? links,
    bool setup = false,
    bool failing = false,
    bool readOnly = false,
    bool moving = false,
  }) => ScreenVariant(
    label: label,
    note: note,
    moving: moving,
    builder: (_) => CajuiScreen(
      title: _month,
      trailing: ScreenTools(readOnly: readOnly, settings: true),
      footer: readOnly ? null : const HomeActions(),
      depth: true,
      cinematic: true,
      replayKey: _month,
      children: [
        if (!readOnly) HomeSyncLine(failing: failing),
        ?notice,
        if (notice != null) const SizedBox(height: CajuiSpacing.lg),
        ..._body(pages, labels, setup: setup && !readOnly, links: links),
      ],
    ),
  );

  /// O carrossel, os primeiros passos quando [setup] e as portas.
  static List<Widget> _body(
    List<Widget> pages,
    List<String> labels, {
    required bool setup,
    List<Widget>? links,
  }) => [
    HomeNumbers.carousel(pages, labels: labels),
    const SizedBox(height: CajuiSpacing.xl),
    if (setup) const HomeSetupCard(),
    ...(links ?? HomeLinks.of()),
  ];

  static ScreenVariant _firstUse() => _ready(
    'Primeiro uso',
    'RN-1050: o plano não é obrigatório. Sem ele, o número é o que já '
        'saiu, e a frase diz onde se cadastra o resto. Os primeiros passos '
        'levam ao que falta configurar, e "Agora não" os dispensa.',
    HomeNumbers.noPlan(),
    labels: HomeNumbers.noPlanLabels,
    setup: true,
    links: HomeLinks.of(
      income: 0,
      outOfPocket: HomeNumbers.firstSpent,
      entries: 3,
      voucher: false,
      debts: false,
    ),
  );

  static ScreenVariant _noIncome() => _ready(
    'Sem renda cadastrada',
    'RN-604: proporção sobre renda zero é indefinida. O cartão mostra um '
        'travessão, nunca 0% nem infinito.',
    HomeNumbers.noIncome(),
    links: HomeLinks.of(income: 0),
  );

  static ScreenVariant _short() => _ready(
    'Mês que não fecha',
    'RN-1060: a falta entra sem brilho e sem alarme, e a frase diz o que '
        'fazer. A primeira página passa a se chamar "Falta".',
    HomeNumbers.short(),
    labels: HomeNumbers.shortLabels,
    links: HomeLinks.of(outOfPocket: HomeNumbers.tightOutOfPocket),
  );

  static ScreenVariant _toReview() => _ready(
    'Para conferir',
    'Comprovantes recebidos e ainda não confirmados: só entram nos números '
        'depois da conferência.',
    HomeNumbers.closing(),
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

  static ScreenVariant _readOnly() => _ready(
    'Consulta pela web',
    'ADR-013: no computador o Painel é só leitura. Sem câmera, sem galeria, '
        'sem "Gastei" e "Recebi" e sem a linha de sincronização: lançar é '
        'no celular.',
    HomeNumbers.closing(),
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
