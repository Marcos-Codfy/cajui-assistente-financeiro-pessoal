import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc_page.dart';
import 'package:gallery/src/docs/components/amount_field_doc.dart';
import 'package:gallery/src/docs/components/amount_text_doc.dart';
import 'package:gallery/src/docs/components/bank_mark_doc.dart';
import 'package:gallery/src/docs/components/batch_card_doc.dart';
import 'package:gallery/src/docs/components/bill_row_doc.dart';
import 'package:gallery/src/docs/components/button_doc.dart';
import 'package:gallery/src/docs/components/card_doc.dart';
import 'package:gallery/src/docs/components/chart_doc.dart';
import 'package:gallery/src/docs/components/chat_doc.dart';
import 'package:gallery/src/docs/components/chip_doc.dart';
import 'package:gallery/src/docs/components/chip_row_doc.dart';
import 'package:gallery/src/docs/components/confidence_doc.dart';
import 'package:gallery/src/docs/components/credit_card_doc.dart';
import 'package:gallery/src/docs/components/disclosure_doc.dart';
import 'package:gallery/src/docs/components/empty_state_doc.dart';
import 'package:gallery/src/docs/components/fill_form_doc.dart';
import 'package:gallery/src/docs/components/glass_doc.dart';
import 'package:gallery/src/docs/components/icon_button_doc.dart';
import 'package:gallery/src/docs/components/list_row_doc.dart';
import 'package:gallery/src/docs/components/meter_doc.dart';
import 'package:gallery/src/docs/components/nav_bar_doc.dart';
import 'package:gallery/src/docs/components/notice_doc.dart';
import 'package:gallery/src/docs/components/picker_chip_doc.dart';
import 'package:gallery/src/docs/components/progress_ring_doc.dart';
import 'package:gallery/src/docs/components/proposal_card_doc.dart';
import 'package:gallery/src/docs/components/report_doc.dart';
import 'package:gallery/src/docs/components/screen_doc.dart';
import 'package:gallery/src/docs/components/section_title_doc.dart';
import 'package:gallery/src/docs/components/select_field_doc.dart';
import 'package:gallery/src/docs/components/sheet_doc.dart';
import 'package:gallery/src/docs/components/skeleton_doc.dart';
import 'package:gallery/src/docs/components/stat_card_doc.dart';
import 'package:gallery/src/docs/components/stepper_doc.dart';
import 'package:gallery/src/docs/components/streaming_text_doc.dart';
import 'package:gallery/src/docs/components/swipe_row_doc.dart';
import 'package:gallery/src/docs/components/switch_doc.dart';
import 'package:gallery/src/docs/components/text_field_doc.dart';
import 'package:gallery/src/docs/components/tile_doc.dart';
import 'package:gallery/src/docs/components/timeline_doc.dart';
import 'package:gallery/src/docs/components/toast_doc.dart';
import 'package:gallery/src/pages/alive/alive_page.dart';
import 'package:gallery/src/pages/components/conversation_page.dart';
import 'package:gallery/src/pages/components/state_page.dart';
import 'package:gallery/src/pages/depth/camera_page.dart';
import 'package:gallery/src/pages/depth/cinematic_page.dart';
import 'package:gallery/src/pages/depth/cover_flow_page.dart';
import 'package:gallery/src/pages/depth/depth_scroll_page.dart';
import 'package:gallery/src/pages/depth/wallet_page.dart';
import 'package:gallery/src/pages/overview/overview_page.dart';
import 'package:gallery/src/pages/patterns/errors_pattern_page.dart';
import 'package:gallery/src/pages/patterns/forms_pattern_page.dart';
import 'package:gallery/src/pages/screens/assistant/assistant_page.dart';
import 'package:gallery/src/pages/screens/capture/capture_page.dart';
import 'package:gallery/src/pages/screens/coach/coach_page.dart';
import 'package:gallery/src/pages/screens/debts/debts_page.dart';
import 'package:gallery/src/pages/screens/entries/entries_page.dart';
import 'package:gallery/src/pages/screens/home/home_page.dart';
import 'package:gallery/src/pages/screens/money/money_page.dart';
import 'package:gallery/src/pages/screens/month/month_page.dart';
import 'package:gallery/src/pages/screens/new_spend/new_spend_page.dart';
import 'package:gallery/src/pages/screens/overview/screen_states_route.dart';
import 'package:gallery/src/pages/screens/settings/settings_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/shared/variant_slug.dart';
import 'package:gallery/src/pages/screens/shortfall/shortfall_compare_page.dart';
import 'package:gallery/src/pages/screens/statement/statement_page.dart';
import 'package:gallery/src/pages/screens/widget/home_widget_page.dart';
import 'package:gallery/src/pages/senses/motion_desk_page.dart';
import 'package:gallery/src/pages/senses/sound_desk_page.dart';
import 'package:gallery/src/pages/start/getting_started_page.dart';
import 'package:gallery/src/pages/tokens/colors_page.dart';
import 'package:gallery/src/pages/tokens/contrast_page.dart';
import 'package:gallery/src/pages/tokens/do_dont_page.dart';
import 'package:gallery/src/pages/tokens/icons_page.dart';
import 'package:gallery/src/pages/tokens/layout_page.dart';
import 'package:gallery/src/pages/tokens/typography_page.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

/// A página do destino [destination]; numa tela do app, aberta no estado
/// [state] do endereço (`sem-rede`), se ele existir nela.
Widget galleryPageOf(GalleryDestination destination, {String? state}) =>
    _pages[destination]!(state);

/// Se o destino tem página. Um teste passa por todos os destinos: destino
/// novo sem página reprova ali, antes de chegar ao navegador.
bool galleryHasPage(GalleryDestination destination) =>
    _pages.containsKey(destination);

/// O estado [state] entre os de [variants], pela posição.
int? _at(List<ScreenVariant> Function() variants, String? state) =>
    variantIndexOf(variants(), state);

/// Um mapa, e não um `switch`: com uma linha por página, a função passava
/// do limite de tamanho, e partir o `switch` em dois tirava a garantia de
/// que ele cobre tudo. Quem garante agora é o teste de [galleryHasPage].
final Map<GalleryDestination, Widget Function(String? state)> _pages = {
  GalleryDestination.overview: (_) => const OverviewPage(),
  GalleryDestination.screenStates: (_) => const ScreenStatesRoute(),
  GalleryDestination.home: (state) =>
      HomePage(initialIndex: _at(HomePage.variants, state) ?? 0),
  GalleryDestination.entries: (state) =>
      EntriesPage(initialIndex: _at(EntriesPage.variants, state) ?? 0),
  GalleryDestination.newSpend: (state) =>
      NewSpendPage(initialIndex: _at(NewSpendPage.variants, state) ?? 0),
  GalleryDestination.settings: (state) =>
      SettingsPage(initialIndex: _at(SettingsPage.variants, state) ?? 0),
  GalleryDestination.assistant: (state) =>
      AssistantPage(initialIndex: _at(AssistantPage.variants, state) ?? 0),
  GalleryDestination.capture: (state) =>
      CapturePage(initialIndex: _at(CapturePage.variants, state)),
  GalleryDestination.statement: (state) =>
      StatementPage(initialIndex: _at(StatementPage.variants, state) ?? 0),
  GalleryDestination.money: (state) =>
      MoneyPage(initialIndex: _at(MoneyPage.variants, state) ?? 0),
  GalleryDestination.coach: (state) =>
      CoachPage(initialIndex: _at(CoachPage.variants, state) ?? 0),
  GalleryDestination.month: (state) =>
      MonthPage(initialIndex: _at(MonthPage.variants, state) ?? 0),
  GalleryDestination.debts: (state) =>
      DebtsPage(initialIndex: _at(DebtsPage.variants, state) ?? 0),
  GalleryDestination.homeWidget: (state) =>
      HomeWidgetPage(initialIndex: _at(HomeWidgetPage.variants, state) ?? 0),
  GalleryDestination.depthScroll: (_) => const DepthScrollPage(),
  GalleryDestination.coverFlow: (_) => const CoverFlowPage(),
  GalleryDestination.cinematic: (_) => const CinematicPage(),
  GalleryDestination.wallet: (_) => const WalletPage(),
  GalleryDestination.camera: (_) => const CameraPage(),
  GalleryDestination.alive: (_) => const AlivePage(),
  GalleryDestination.motionDesk: (_) => const MotionDeskPage(),
  GalleryDestination.soundDesk: (_) => const SoundDeskPage(),
  GalleryDestination.states: (_) => const StatePage(),
  GalleryDestination.conversation: (_) => const ConversationPage(),
  GalleryDestination.doDont: (_) => const DoDontPage(),
  GalleryDestination.gettingStarted: (_) => const GettingStartedPage(),
  GalleryDestination.forms: (_) => const FormsPatternPage(),
  GalleryDestination.errors: (_) => const ErrorsPatternPage(),
  GalleryDestination.button: (_) => ComponentDocPage(doc: buttonDoc),
  GalleryDestination.iconButton: (_) => ComponentDocPage(doc: iconButtonDoc),
  GalleryDestination.chip: (_) => ComponentDocPage(doc: chipDoc),
  GalleryDestination.chipRow: (_) => ComponentDocPage(doc: chipRowDoc),
  GalleryDestination.pickerChip: (_) => ComponentDocPage(doc: pickerChipDoc),
  GalleryDestination.stepper: (_) => ComponentDocPage(doc: stepperDoc),
  GalleryDestination.creditCard: (_) => ComponentDocPage(doc: creditCardDoc),
  GalleryDestination.bankMark: (_) => ComponentDocPage(doc: bankMarkDoc),
  GalleryDestination.progressRing: (_) =>
      ComponentDocPage(doc: progressRingDoc),
  GalleryDestination.disclosure: (_) => ComponentDocPage(doc: disclosureDoc),
  GalleryDestination.toast: (_) => ComponentDocPage(doc: toastDoc),
  GalleryDestination.proposalCard: (_) =>
      ComponentDocPage(doc: proposalCardDoc),
  GalleryDestination.fillForm: (_) => ComponentDocPage(doc: fillFormDoc),
  GalleryDestination.batchCard: (_) => ComponentDocPage(doc: batchCardDoc),
  GalleryDestination.report: (_) => ComponentDocPage(doc: reportDoc),
  GalleryDestination.toggle: (_) => ComponentDocPage(doc: switchDoc),
  GalleryDestination.navBar: (_) => ComponentDocPage(doc: navBarDoc),
  GalleryDestination.textField: (_) => ComponentDocPage(doc: textFieldDoc),
  GalleryDestination.amountField: (_) => ComponentDocPage(doc: amountFieldDoc),
  GalleryDestination.selectField: (_) => ComponentDocPage(doc: selectFieldDoc),
  GalleryDestination.amountText: (_) => ComponentDocPage(doc: amountTextDoc),
  GalleryDestination.card: (_) => ComponentDocPage(doc: cardDoc),
  GalleryDestination.tile: (_) => ComponentDocPage(doc: tileDoc),
  GalleryDestination.statCard: (_) => ComponentDocPage(doc: statCardDoc),
  GalleryDestination.meter: (_) => ComponentDocPage(doc: meterDoc),
  GalleryDestination.listRow: (_) => ComponentDocPage(doc: listRowDoc),
  GalleryDestination.swipeRow: (_) => ComponentDocPage(doc: swipeRowDoc),
  GalleryDestination.sectionTitle: (_) =>
      ComponentDocPage(doc: sectionTitleDoc),
  GalleryDestination.confidence: (_) => ComponentDocPage(doc: confidenceDoc),
  GalleryDestination.notice: (_) => ComponentDocPage(doc: noticeDoc),
  GalleryDestination.emptyState: (_) => ComponentDocPage(doc: emptyStateDoc),
  GalleryDestination.skeleton: (_) => ComponentDocPage(doc: skeletonDoc),
  GalleryDestination.screen: (_) => ComponentDocPage(doc: screenDoc),
  GalleryDestination.sheet: (_) => ComponentDocPage(doc: sheetDoc),
  GalleryDestination.chat: (_) => ComponentDocPage(doc: chatDoc),
  GalleryDestination.chart: (_) => ComponentDocPage(doc: chartDoc),
  GalleryDestination.billRow: (_) => ComponentDocPage(doc: billRowDoc),
  GalleryDestination.timeline: (_) => ComponentDocPage(doc: timelineDoc),
  GalleryDestination.streamingText: (_) =>
      ComponentDocPage(doc: streamingTextDoc),
  GalleryDestination.glass: (_) => ComponentDocPage(doc: glassDoc),
  GalleryDestination.colors: (_) => const ColorsPage(),
  GalleryDestination.shortfall: (_) => const ShortfallComparePage(),
  GalleryDestination.contrast: (_) => const ContrastPage(),
  GalleryDestination.typography: (_) => const TypographyPage(),
  GalleryDestination.layout: (_) => const LayoutPage(),
  GalleryDestination.icons: (_) => const IconsPage(),
};
