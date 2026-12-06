import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_action.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_state.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Leitura das notificações": se o Cajui está ouvindo os avisos do banco,
/// o que fazer quando o sistema desliga a leitura, e o que aconteceu com
/// os últimos avisos (BL-134).
///
/// Nasceu do Poco, onde a leitura falhava "do nada": o sistema da Xiaomi
/// desliga o leitor para poupar bateria, e nada na tela dizia isso.
class NoticeHealthPage extends ConsumerStatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  ConsumerState<NoticeHealthPage> createState() => _NoticeHealthPageState();
}

class _NoticeHealthPageState extends ConsumerState<NoticeHealthPage>
    with WidgetsBindingObserver {
  NoticeHealthViewModel get _viewModel =>
      ref.read(noticeHealthViewModelProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A pessoa volta das telas do sistema: é na volta que se sabe o que ela
  /// liberou.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_viewModel.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(noticeHealthViewModelProvider);
    return CajuiScreen(
      title: 'Leitura das notificações',
      onBack: context.back,
      children: switch (state) {
        NoticeHealthLoading() => const [CajuiSkeleton(height: 120)],
        NoticeHealthUnsupported() => [
          _muted(context, 'A leitura das notificações existe só no Android.'),
        ],
        NoticeHealthReady() => _ready(context, state),
      },
    );
  }

  List<Widget> _ready(BuildContext context, NoticeHealthReady state) => [
    CajuiListRow(
      title: state.status,
      subtitle: state.explanation,
      trailing: _actionButton(state.action),
    ),
    const SizedBox(height: CajuiSpacing.lg),
    ..._keepAwake(context, state),
    const SizedBox(height: CajuiSpacing.xl),
    const CajuiSectionTitle('Últimos avisos'),
    if (state.lines.isEmpty)
      _muted(context, 'Nenhum aviso de banco lido ainda.')
    else
      for (final line in state.lines) CajuiListRow(title: line),
  ];

  /// O que só a pessoa libera para o sistema não desligar a leitura de
  /// novo.
  List<Widget> _keepAwake(BuildContext context, NoticeHealthReady state) => [
    _muted(
      context,
      'Para o sistema não desligar a leitura de novo, libere o que está '
      'abaixo. O Cajui só acorda quando chega aviso de banco.',
    ),
    if (state.showAutostart)
      CajuiListRow(
        title: 'Início automático',
        subtitle: 'No Poco e no Redmi vem desligado e derruba a leitura.',
        semanticLabel: 'Início automático, abrir',
        onPressed: _viewModel.openAutostart,
      ),
    CajuiListRow(
      title: 'Bateria sem restrição',
      subtitle: state.batteryFree
          ? 'Liberada.'
          : 'O sistema pode pôr o Cajui para dormir e perder avisos.',
      semanticLabel: 'Bateria sem restrição, abrir',
      onPressed: state.batteryFree ? null : _viewModel.openBattery,
    ),
  ];

  Widget? _actionButton(NoticeHealthAction? action) => switch (action) {
    null => null,
    NoticeHealthAction.grant => CajuiButton(
      label: 'Dar acesso',
      size: CajuiButtonSize.compact,
      onPressed: () => _viewModel.act(action),
    ),
    NoticeHealthAction.rebind => CajuiButton(
      label: 'Religar',
      size: CajuiButtonSize.compact,
      onPressed: () => _viewModel.act(action),
    ),
  };

  static Widget _muted(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Text(
      text,
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }
}
