import 'dart:async';

import 'package:cajui/src/core/feedback/undo_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mostra o "Desfazer" por cima de qualquer tela: quem apaga um cartão volta
/// para a lista, e o aviso precisa ir junto.
class UndoHost extends ConsumerWidget {
  /// Envolve [child].
  const new({required this.child, super.key});

  /// O app.
  final Widget child;

  /// A altura do rodapé com os botões e as abas, que o aviso não cobre.
  static const double _aboveFooter = 148;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offer = ref.watch(undoProvider);
    final model = ref.read(undoProvider.notifier);
    return Stack(
      children: [
        child,
        if (offer != null)
          Positioned(
            left: CajuiSpacing.lg,
            right: CajuiSpacing.lg,
            // A barra de gestos do Android empurra o rodapé para cima.
            bottom: _aboveFooter + MediaQuery.viewPaddingOf(context).bottom,
            child: CajuiToast(
              key: ObjectKey(offer),
              message: offer.message,
              actionLabel: 'Desfazer',
              onAction: () {
                CajuiFeedbackScope.of(context).undone();
                unawaited(model.undo());
              },
              onDismiss: model.dismiss,
            ),
          ),
      ],
    );
  }
}
