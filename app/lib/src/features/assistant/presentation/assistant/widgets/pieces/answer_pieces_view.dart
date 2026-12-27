import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/bills_piece_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/report_piece_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/setting_change_card.dart';
import 'package:cajui/src/features/assistant/presentation/screen_opener.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O que o app desenha junto da resposta da Juju (RN-1200): as contas, os
/// ajustes, o relatório e o botão da tela. A mesma peça serve à conversa
/// escrita e à conversa por voz.
class AnswerPiecesView extends StatelessWidget {
  /// Cria as peças de uma resposta.
  const new({required this.reply, super.key});

  /// A resposta que trouxe as peças.
  final AssistantAnswered reply;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.sm,
    children: [
      for (final piece in reply.pieces) ?_piece(context, piece),
      for (final change in reply.changes)
        CajuiEntrance(child: SettingChangeCard(change)),
    ],
  );

  Widget? _piece(BuildContext context, AnswerPiece piece) => switch (piece) {
    BillsPiece() => const BillsPieceView(),
    ReportPiece() => ReportPieceView(month: piece.month, reading: reply.text),
    // O ajuste é desenhado a partir do que mudou, com o valor de antes.
    SettingPiece() => null,
    ScreenPiece() => Align(
      alignment: Alignment.centerLeft,
      child: CajuiButton(
        label: ScreenOpener.labelOf(piece.screen),
        variant: CajuiButtonVariant.secondary,
        onPressed: () => unawaited(ScreenOpener.open(context, piece)),
      ),
    ),
  };
}
