import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/samples/live_card_form.dart';

/// Dois cartões ditos numa frase só: um pronto, outro à espera do dia.
class LiveBatch extends StatefulWidget {
  /// Cria a lista.
  const new({super.key});

  @override
  State<LiveBatch> createState() => _LiveBatchState();
}

class _LiveBatchState extends State<LiveBatch> {
  static const _first = 'Arara';
  static const _second = 'Jabuti';

  static const _ready = LiveCardForm(
    name: _first,
    closingDay: 3,
    dueDay: 10,
    isFramed: false,
  );

  String? _open = _second;
  bool _isReady = false;
  bool _saved = false;

  void _toggle(String name) =>
      setState(() => _open = _open == name ? null : name);

  @override
  Widget build(BuildContext context) => CajuiBatchCard(
    title: _saved ? '2 guardados' : '2 para guardar',
    confirmLabel: 'Guardar tudo',
    onConfirm: _isReady && !_saved ? () => setState(() => _saved = true) : null,
    cancelLabel: 'Nenhum',
    onCancel: _saved ? null : () {},
    children: [
      _row(
        _first,
        'Fechamento dia 3 · Vencimento dia 10',
        isReady: true,
        form: _ready,
      ),
      _row(
        _second,
        _isReady ? 'Pronto para guardar' : 'Falta: vencimento',
        isReady: _isReady,
        form: LiveCardForm(
          name: _second,
          closingDay: 5,
          isFramed: false,
          onReady: () => setState(() => _isReady = true),
        ),
      ),
    ],
  );

  Widget _row(
    String name,
    String subtitle, {
    required bool isReady,
    required Widget form,
  }) => CajuiBatchRow(
    title: name,
    subtitle: subtitle,
    isReady: isReady,
    isOpen: _open == name,
    onPressed: () => _toggle(name),
    child: form,
  );
}
