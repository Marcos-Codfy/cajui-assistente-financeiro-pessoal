import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// O aviso ocupa a linha inteira no app; aqui ganha uma largura de
/// celular, para os exemplares lado a lado não ficarem cada um de um jeito.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

DocSpecimen _intent(String label, CajuiNoticeIntent intent, String what) => (
  label: label,
  api: 'intent: CajuiNoticeIntent.${intent.name}',
  builder: (_) => _sized(CajuiNotice(what: what, intent: intent)),
);

/// O aviso: o que aconteceu, o que significa e o que dá para fazer agora.
final ComponentDoc noticeDoc = ComponentDoc(
  name: 'Aviso',
  api: 'CajuiNotice',
  summary:
      'O aviso que fica na tela até a pessoa agir ou fechar. Segue a fórmula '
      'do guia de voz: o que aconteceu, o que isso significa e a saída.',
  exampleWidth: 360,
  example: (_) => const CajuiNotice(
    what: 'Não consegui ler este comprovante.',
    meaning: 'O arquivo está guardado; nada foi perdido.',
    primaryAction: CajuiNoticeAction(
      label: 'Tirar outra foto',
      onPressed: _nothing,
    ),
    secondaryAction: CajuiNoticeAction(
      label: 'Digitar os dados',
      onPressed: _nothing,
    ),
    onDismiss: _nothing,
  ),
  useWhen: const [
    'Para todo erro que a pessoa precisa ler, com o texto do catálogo de erros.',
    'Para um estado que vale saber e continua valendo: sem conexão, a falta do mês.',
  ],
  avoidWhen: const [
    'Para confirmar uma ação que acabou de dar certo: o som e o próprio item na lista já dizem.',
    'Para a tela sem dados: use o estado vazio (CajuiEmptyState), que convida ao primeiro passo.',
    'Para um aviso que some sozinho: não existe no Cajui, porque quem lê devagar perde a mensagem.',
  ],
  variants: [
    _intent(
      'Informação',
      CajuiNoticeIntent.info,
      'Sem conexão agora. O lançamento sobe depois.',
    ),
    _intent(
      'Deu certo',
      CajuiNoticeIntent.positive,
      'A conta de luz foi paga e saiu da lista.',
    ),
    _intent(
      'Atenção',
      CajuiNoticeIntent.attention,
      r'Faltam R$ 120,00 para fechar o mês.',
    ),
    _intent(
      'Perigo',
      CajuiNoticeIntent.danger,
      'Não consegui abrir os dados guardados.',
    ),
  ],
  states: [
    (
      label: 'Só o que aconteceu',
      api: 'what',
      builder: (_) =>
          _sized(const CajuiNotice(what: 'A Juju está fora do ar agora.')),
    ),
    (
      label: 'Com uma saída',
      api: 'primaryAction',
      builder: (_) => _sized(
        const CajuiNotice(
          what: 'A Juju está fora do ar agora.',
          meaning: 'O resto do app funciona normalmente.',
          primaryAction: CajuiNoticeAction(
            label: 'Tentar de novo',
            onPressed: _nothing,
          ),
        ),
      ),
    ),
    (
      label: 'Com fechar',
      api: 'onDismiss',
      builder: (_) => _sized(
        const CajuiNotice(
          what: 'O cartão fecha a fatura amanhã.',
          intent: CajuiNoticeIntent.info,
          onDismiss: _nothing,
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'what',
      type: 'String',
      byDefault: null,
      meaning:
          'O que aconteceu, numa frase: "Não consegui ler este comprovante."',
    ),
    (
      name: 'meaning',
      type: 'String?',
      byDefault: null,
      meaning: 'O que isso significa para a pessoa, logo abaixo, mais apagado.',
    ),
    (
      name: 'intent',
      type: 'CajuiNoticeIntent',
      byDefault: 'attention',
      meaning:
          'O tom: info, positive, attention ou danger. Falta do mês é '
          'attention; danger é só para dado em risco ou ação sem volta.',
    ),
    (
      name: 'primaryAction',
      type: 'CajuiNoticeAction?',
      byDefault: null,
      meaning: 'A saída principal, em botão secundário compacto.',
    ),
    (
      name: 'secondaryAction',
      type: 'CajuiNoticeAction?',
      byDefault: null,
      meaning: 'A saída alternativa, em botão discreto compacto.',
    ),
    (
      name: 'onDismiss',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Se dado, mostra o botão de fechar no canto.',
    ),
  ],
  code: '''
CajuiNotice(
  what: 'Não consegui ler este comprovante.',
  meaning: 'O arquivo está guardado; nada foi perdido.',
  primaryAction: CajuiNoticeAction(
    label: 'Tirar outra foto',
    onPressed: capture.retry,
  ),
  secondaryAction: CajuiNoticeAction(
    label: 'Digitar os dados',
    onPressed: capture.typeIn,
  ),
)''',
  accessibility: const [
    'É uma região viva: o leitor de tela anuncia o aviso quando ele aparece.',
    'Cada intenção tem ícone próprio, então o sentido nunca depende só da cor.',
    'O botão de fechar tem o nome "Fechar aviso" e alvo de toque de 48.',
    'Quem usa precisa escrever o texto a partir do catálogo de erros, sem exclamação e sem julgamento.',
  ],
  rules: const [
    (
      good: 'Termine em uma saída: "Tentar de novo", "Digitar os dados".',
      bad: 'Dizer só o que deu errado e deixar a pessoa sem caminho.',
    ),
    (
      good:
          r'Use attention para a falta do mês: "Faltam R$ 120,00 para fechar".',
      bad: 'Pintar de perigo um mês que não fechou, como se fosse alarme.',
    ),
  ],
);
