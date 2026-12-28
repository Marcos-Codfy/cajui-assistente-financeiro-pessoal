import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O campo de pergunta da Juju como no app: o microfone dentro do campo e, ao
/// lado, enviar quando há texto ou conversar por voz quando não há. Tocar no
/// campo mostra embaixo o modelo que responde (28/12/2026). Enquanto a
/// resposta chega, o campo continua livre e o microfone dá lugar ao botão de
/// parar.
class JujuComposer extends StatefulWidget {
  /// Cria o campo; com [answering], há uma resposta chegando.
  const new({
    this.answering = false,
    this.writing = false,
    this.model = 'Juju Pro',
    this.onModel,
    super.key,
  });

  /// Se a Juju está respondendo agora.
  final bool answering;

  /// Se já aparece como quem está escrevendo.
  final bool writing;

  /// O modelo em uso.
  final String model;

  /// Abre a escolha do modelo.
  final VoidCallback? onModel;

  @override
  State<JujuComposer> createState() => _JujuComposerState();
}

class _JujuComposerState extends State<JujuComposer> {
  late final _text = TextEditingController(
    text: widget.writing ? 'Como estou este mês?' : '',
  );
  final _focus = FocusNode();

  bool get _isWriting => widget.writing || _focus.hasFocus;
  bool get _hasText => _text.text.trim().isNotEmpty;

  void _nothing() {}

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_refresh)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: CajuiSpacing.sm,
        children: [
          Expanded(child: _field()),
          if (_hasText) _send() else _talk(),
        ],
      ),
      CajuiUnfold(child: _isWriting ? _model() : null),
    ],
  );

  Widget _field() => CajuiTextField(
    label: 'Sua pergunta',
    hint: 'Quanto eu tenho agora?',
    controller: _text,
    focusNode: _focus,
    onChanged: (_) => _refresh(),
    textInputAction: TextInputAction.send,
    trailing: CajuiIconButton(
      icon: widget.answering ? CajuiIconData.stop : CajuiIconData.microphone,
      semanticLabel: widget.answering ? 'Parar a resposta' : 'Ditar a pergunta',
      onPressed: _nothing,
    ),
  );

  Widget _send() => CajuiIconButton(
    icon: CajuiIconData.arrowUp,
    semanticLabel: 'Enviar',
    variant: CajuiButtonVariant.primary,
    onPressed: widget.answering ? null : () => setState(_text.clear),
  );

  Widget _talk() => CajuiIconButton(
    icon: CajuiIconData.voiceWave,
    semanticLabel: 'Conversar por voz',
    onPressed: widget.answering ? null : _nothing,
  );

  Widget _model() => Align(
    alignment: Alignment.centerLeft,
    child: CajuiPickerChip(
      label: widget.model,
      semanticLabel: 'Modelo do chat: ${widget.model}. Trocar',
      onPressed: widget.onModel ?? _nothing,
    ),
  );
}
