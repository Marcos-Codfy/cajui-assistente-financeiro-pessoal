import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _sized(Widget child) => SizedBox(width: 340, child: child);

/// O exemplo vivo: a conta é paga, o aviso aparece, e "Desfazer" volta atrás.
/// Quem tira o aviso da tela no fim do tempo é o app; aqui ele fica até um
/// toque, para dar tempo de olhar.
class _LiveToast extends StatefulWidget {
  const new();

  @override
  State<_LiveToast> createState() => _LiveToastState();
}

class _LiveToastState extends State<_LiveToast> {
  int _run = 0;
  bool _shown = false;

  void _hide() => setState(() => _shown = false);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: CajuiSpacing.lg,
    children: [
      CajuiButton(
        label: 'Paguei a energia',
        variant: CajuiButtonVariant.secondary,
        onPressed: () => setState(() {
          _shown = true;
          _run++;
        }),
      ),
      if (_shown)
        CajuiToast(
          key: ValueKey(_run),
          message: 'Energia paga',
          actionLabel: 'Desfazer',
          onAction: _hide,
          onDismiss: _hide,
        ),
    ],
  );
}

/// O aviso com desfazer: aparece no rodapé depois de uma ação.
final ComponentDoc toastDoc = ComponentDoc(
  name: 'Aviso com desfazer',
  api: 'CajuiToast',
  summary:
      'Diz o que acabou de acontecer e deixa voltar atrás. O fio embaixo '
      'mostra quanto tempo o "Desfazer" ainda fica.',
  exampleWidth: 360,
  example: (_) => const _LiveToast(),
  useWhen: const [
    'Depois de pagar, guardar ou apagar algo que dá para desfazer.',
  ],
  avoidWhen: const [
    'Para erro: use o aviso (CajuiNotice), que não some sozinho.',
    'Para algo que a pessoa precisa ler antes de seguir: use a folha (CajuiSheet).',
  ],
  variants: [
    (
      label: 'Só a mensagem',
      api: 'message',
      builder: (_) => _sized(const CajuiToast(message: 'Cartão guardado')),
    ),
    (
      label: 'Com desfazer',
      api: "actionLabel: 'Desfazer'",
      builder: (_) => _sized(
        CajuiToast(
          message: 'Parcela apagada',
          actionLabel: 'Desfazer',
          onAction: () {},
        ),
      ),
    ),
    (
      label: 'Com fechar',
      api: 'onDismiss',
      builder: (_) => _sized(
        CajuiToast(
          message: 'Parcela apagada',
          actionLabel: 'Desfazer',
          onAction: () {},
          onDismiss: () {},
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'message',
      type: 'String',
      byDefault: null,
      meaning: 'O que aconteceu, em poucas palavras.',
    ),
    (
      name: 'actionLabel',
      type: 'String?',
      byDefault: 'null',
      meaning: 'O texto do botão. Nulo esconde o botão.',
    ),
    (
      name: 'onAction',
      type: 'VoidCallback?',
      byDefault: 'null',
      meaning: 'Chamado ao tocar no botão.',
    ),
    (
      name: 'onDismiss',
      type: 'VoidCallback?',
      byDefault: 'null',
      meaning: 'Se presente, mostra o botão de fechar.',
    ),
    (
      name: 'duration',
      type: 'Duration?',
      byDefault: 'CajuiDurations.undo',
      meaning: 'O tempo do fio. Deve ser o mesmo em que o app tira o aviso.',
    ),
  ],
  code: '''
CajuiToast(
  key: ValueKey(offer.id),
  message: offer.message,
  actionLabel: 'Desfazer',
  onAction: controller.undo,
  onDismiss: controller.close,
)''',
  accessibility: const [
    'O leitor de tela anuncia a mensagem quando ela aparece.',
    'O aviso usa o tema contrário ao da tela, com pares de cor já conferidos.',
    'Com a letra grande, o botão desce para baixo da mensagem.',
    'Quem usa precisa deixar outro caminho para desfazer, porque o aviso some.',
  ],
  rules: const [
    (
      good: 'Mostre um aviso por vez, sempre o mais novo.',
      bad: 'Empilhar avisos até cobrir os botões do rodapé.',
    ),
  ],
);
