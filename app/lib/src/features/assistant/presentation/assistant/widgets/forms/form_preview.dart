import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O desenho do que está sendo cadastrado: o cartão aparece com o nome e a
/// cor do banco, e os dias entram nele conforme a pessoa escolhe.
class FormPreview extends StatelessWidget {
  const new _({required this.name, required this.detail});

  static const _cardTool = 'cadastrar_cartao';
  static const double _width = 200;

  /// O desenho de [proposal]; nulo no que não tem desenho próprio.
  static Widget? of(AssistantProposal proposal) {
    if (proposal.tool != _cardTool) return null;
    String day(String name) {
      final value = proposal.fields
          .where((field) => field.name == name)
          .firstOrNull
          ?.value;
      return value is int ? 'dia $value' : '…';
    }

    return FormPreview._(
      name: proposal.subject,
      detail: 'fecha ${day('dia_fechamento')} · vence ${day('dia_vencimento')}',
    );
  }

  /// O nome do cartão.
  final String name;

  /// Os dias, na frente do plástico.
  final String detail;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _width),
        child: CajuiCreditCard3D(
          name: name,
          detail: detail,
          skin: CajuiCardSkin.guess(name) ?? CajuiCardSkin.cajui,
        ),
      ),
    ),
  );
}
