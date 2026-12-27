import 'package:design_system/src/components/card/cajui_card.dart';
import 'package:design_system/src/components/chat/proposal_actions.dart';
import 'package:design_system/src/components/form/cajui_fill_field.dart';
import 'package:design_system/src/components/form/fill_field_tile.dart';
import 'package:design_system/src/motion/cajui_unfold.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// A ficha que se completa na conversa (25/12/2026): cada dado é uma
/// plaquinha que se corrige com um toque, e o que falta aparece em destaque.
///
/// O preenchimento abre embaixo da plaquinha tocada, no mesmo cartão: a
/// pessoa não troca de tela nem digita o que dá para escolher.
class CajuiFillForm extends StatelessWidget {
  /// Cria a ficha.
  const new({
    required this.title,
    required this.fields,
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.preview,
    this.openField,
    this.onField,
    this.editor,
    this.isBusy = false,
    this.isDestructive = false,
    this.isFramed = true,
    super.key,
  });

  /// A frase do alto: "Cartão novo".
  final String title;

  /// Os dados, na ordem em que se leem.
  final List<CajuiFillField> fields;

  /// O desenho do que está sendo criado, no alto: o cartão ganhando nome e
  /// cor.
  final Widget? preview;

  /// O campo que está sendo preenchido.
  final String? openField;

  /// Avisa o campo tocado; nulo quando a ficha só se lê.
  final ValueChanged<String>? onField;

  /// Como se preenche o campo aberto: o calendário, o valor, as opções.
  final Widget? editor;

  /// O botão que confirma.
  final String confirmLabel;

  /// Confirma. Nulo enquanto falta um dado.
  final VoidCallback? onConfirm;

  /// O botão que deixa para lá.
  final String cancelLabel;

  /// Deixa para lá.
  final VoidCallback? onCancel;

  /// Se a confirmação está a caminho.
  final bool isBusy;

  /// Se confirmar apaga algo: o botão muda de cor.
  final bool isDestructive;

  /// Se tem o próprio cartão em volta. Dentro de uma lista de fichas, o
  /// cartão é o da lista.
  final bool isFramed;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (preview case final drawing?) ...[
          drawing,
          const SizedBox(height: CajuiSpacing.md),
        ],
        Semantics(
          liveRegion: true,
          child: Text(title, style: theme.typography.bodyStrong),
        ),
        const SizedBox(height: CajuiSpacing.sm),
        ..._rows(context),
        CajuiUnfold(child: _editor()),
        const SizedBox(height: CajuiSpacing.sm),
        _actions(),
      ],
    );
    return isFramed
        ? CajuiCard(
            padding: const EdgeInsets.all(CajuiSpacing.lg),
            child: content,
          )
        : content;
  }

  Widget? _editor() => switch (editor) {
    null => null,
    final Widget open => Padding(
      key: ValueKey(openField),
      padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.sm),
      child: open,
    ),
  };

  /// Dentro da lista, a ficha incompleta só oferece "Tirar": quatro botões,
  /// dois deles desligados, não diziam o que fazer.
  Widget _actions() => ProposalActions(
    hidesConfirm: !isFramed && onConfirm == null && !isBusy,
    confirmLabel: confirmLabel,
    onConfirm: onConfirm,
    cancelLabel: cancelLabel,
    onCancel: onCancel,
    isBusy: isBusy,
    isDestructive: isDestructive,
  );

  /// As plaquinhas, duas por linha; a larga, ou a letra grande, ocupa a linha
  /// inteira.
  List<Widget> _rows(BuildContext context) {
    final single = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final rows = <List<CajuiFillField>>[];
    for (final field in fields) {
      final last = rows.lastOrNull;
      final fits =
          !single &&
          !field.isWide &&
          last != null &&
          last.length == 1 &&
          !last.first.isWide;
      fits ? last.add(field) : rows.add([field]);
    }
    return [for (final row in rows) _row(row)];
  }

  Widget _row(List<CajuiFillField> row) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CajuiSpacing.sm,
        children: [for (final field in row) Expanded(child: _tile(field))],
      ),
    ),
  );

  Widget _tile(CajuiFillField field) => FillFieldTile(
    key: ValueKey(field.id),
    field: field,
    isOpen: field.id == openField,
    onPressed: switch (onField) {
      null => null,
      final open => () => open(field.id),
    },
  );
}
