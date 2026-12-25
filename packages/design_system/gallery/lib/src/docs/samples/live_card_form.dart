import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Um cartão que se cadastra na conversa, vivo: toque num campo, escolha o
/// dia e veja o plástico mudar. Serve à página do componente e às telas da
/// Juju.
class LiveCardForm extends StatefulWidget {
  /// Cria a ficha do cartão [name]. O dia que não veio é perguntado.
  const new({
    required this.name,
    this.closingDay,
    this.dueDay,
    this.isFramed = true,
    this.onReady,
    super.key,
  });

  /// O nome do cartão.
  final String name;

  /// O dia em que a fatura fecha.
  final int? closingDay;

  /// O dia em que ela vence.
  final int? dueDay;

  /// Se é um cartão sozinho; dentro da lista de vários, não.
  final bool isFramed;

  /// Avisa que não falta mais nada.
  final VoidCallback? onReady;

  @override
  State<LiveCardForm> createState() => _LiveCardFormState();
}

class _LiveCardFormState extends State<LiveCardForm> {
  static const _closing = 'closing';
  static const _due = 'due';

  late int? _closingDay = widget.closingDay;
  late int? _dueDay = widget.dueDay;
  late String? _open = _firstMissing;
  bool _saved = false;

  bool get _isReady => _closingDay != null && _dueDay != null;

  String? get _firstMissing => _closingDay == null
      ? _closing
      : _dueDay == null
      ? _due
      : null;

  static String _day(int? day) => day == null ? '…' : 'dia $day';

  void _choose(int day) {
    setState(() {
      _open == _closing ? _closingDay = day : _dueDay = day;
      _open = _firstMissing;
    });
    if (_isReady) widget.onReady?.call();
  }

  @override
  Widget build(BuildContext context) => CajuiFillForm(
    title: _saved ? 'Guardado' : 'Cartão novo',
    preview: ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: 200,
          child: CajuiCreditCard3D(
            name: widget.name,
            detail: 'fecha ${_day(_closingDay)} · vence ${_day(_dueDay)}',
            skin: CajuiCardSkin.guess(widget.name) ?? CajuiCardSkin.cajui,
          ),
        ),
      ),
    ),
    fields: [
      CajuiFillField(id: 'name', label: 'Nome', value: widget.name),
      _field(_closing, 'Fechamento', _closingDay),
      _field(_due, 'Vencimento', _dueDay),
    ],
    openField: _open,
    onField: _saved ? null : _toggle,
    editor: _open == null ? null : _editor(),
    confirmLabel: 'Guardar',
    onConfirm: _isReady && !_saved ? () => setState(() => _saved = true) : null,
    cancelLabel: widget.isFramed ? 'Agora não' : 'Tirar',
    onCancel: _saved ? null : () {},
    isFramed: widget.isFramed,
  );

  void _toggle(String id) {
    if (id != 'name') setState(() => _open = _open == id ? null : id);
  }

  static CajuiFillField _field(String id, String label, int? day) =>
      CajuiFillField(
        id: id,
        label: label,
        value: day == null ? null : 'dia $day',
        isMissing: day == null,
      );

  Widget _editor() => CajuiDayGrid(
    key: ValueKey(_open),
    semanticLabel: _open == _closing ? 'Fechamento' : 'Vencimento',
    selected: _open == _closing ? _closingDay : _dueDay,
    onSelected: _choose,
  );
}
