import 'dart:collection';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Monta o filho caro um por quadro, numa fila, mostrando [placeholder] até
/// chegar a vez dele.
///
/// Uma fileira de miniaturas monta oito telas inteiras do app quando entra
/// na vista; montadas no mesmo quadro, a rolagem dava um tranco. Na fila,
/// cada quadro paga uma só, e a rolagem segue lisa enquanto elas aparecem.
class DeferredBuild extends StatefulWidget {
  /// Cria a montagem adiada de [builder].
  const new({required this.builder, required this.placeholder, super.key});

  /// O filho caro.
  final WidgetBuilder builder;

  /// O que aparece até a vez dele: leve, do mesmo tamanho.
  final Widget placeholder;

  @override
  State<DeferredBuild> createState() => _DeferredBuildState();
}

class _DeferredBuildState extends State<DeferredBuild> {
  static final Queue<_DeferredBuildState> _queue = Queue();
  static bool _scheduled = false;

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _queue.add(this);
    _schedule();
  }

  /// Pede o próximo quadro e, nele, libera o primeiro da fila que ainda
  /// estiver montado.
  static void _schedule() {
    if (_scheduled || _queue.isEmpty) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _releaseNext();
      _schedule();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  static void _releaseNext() {
    while (_queue.isNotEmpty) {
      final next = _queue.removeFirst();
      if (!next.mounted) continue;
      next.setState(() => next._ready = true);
      return;
    }
  }

  @override
  void dispose() {
    _queue.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ready ? widget.builder(context) : widget.placeholder;
}
