import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// O campo de texto: tudo o que a pessoa escreve, com o rótulo sempre à vista.
final ComponentDoc textFieldDoc = ComponentDoc(
  name: 'Campo de texto',
  api: 'CajuiTextField',
  summary:
      'Onde a pessoa escreve: a descrição do gasto, o nome de um cartão, a '
      'pergunta para a Juju. O rótulo fica sempre à vista, acima do campo.',
  exampleWidth: 360,
  example: (_) => const CajuiTextField(
    label: 'O que foi',
    hint: 'Ex.: Mercado do bairro',
    helper: 'Diga o que comprou; por onde pagou vem depois.',
  ),
  useWhen: const [
    'Para texto livre e curto: descrição, nome do cartão, observação.',
    'Com keyboardType e inputFormatters, para números que não são dinheiro, como o dia de fechamento.',
  ],
  avoidWhen: const [
    'Para valor em reais: use o campo de valor (CajuiAmountField), que entrega centavos.',
    'Para escolher de uma lista fechada, como a categoria: use o campo de escolha (CajuiSelectField).',
    'Para a conversa com a Juju: use a caixa de pergunta da conversa (CajuiChatPrompt).',
  ],
  variants: [
    (
      label: 'Com dica e apoio',
      api: "hint: 'Ex.: Nubank', helper: '…'",
      builder: (_) => const CajuiTextField(
        label: 'Nome do cartão',
        hint: 'Ex.: Nubank',
        helper: 'Aparece no extrato, em "por onde pagou".',
      ),
    ),
    (
      label: 'Com teto de caracteres',
      api: 'maxLength: 40',
      builder: (_) => const CajuiTextField(
        label: 'Observação',
        hint: 'Ex.: dividido com a Ana',
        maxLength: 40,
      ),
    ),
  ],
  states: [
    (
      label: 'Repouso',
      api: null,
      builder: (_) => const CajuiTextField(label: 'O que foi'),
    ),
    (
      label: 'Com erro, vindo do catálogo',
      api: "error: 'O dia precisa ficar entre 1 e 31…'",
      builder: (_) => const CajuiTextField(
        label: 'Dia de fechamento',
        error: 'O dia precisa ficar entre 1 e 31.',
      ),
    ),
    (
      label: 'Desabilitado',
      api: 'enabled: false',
      builder: (_) => const CajuiTextField(
        label: 'Forma de pagamento',
        hint: 'Vale alimentação',
        enabled: false,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O nome do campo, sempre visível acima dele.',
    ),
    (
      name: 'controller',
      type: 'TextEditingController?',
      byDefault: null,
      meaning: 'Controla o texto. Sem ele, o campo cria o próprio.',
    ),
    (
      name: 'hint',
      type: 'String?',
      byDefault: null,
      meaning: 'Um exemplo de preenchimento. Some ao digitar; não substitui o rótulo.',
    ),
    (
      name: 'helper',
      type: 'String?',
      byDefault: null,
      meaning: 'Texto de apoio, embaixo do campo.',
    ),
    (
      name: 'error',
      type: 'String?',
      byDefault: null,
      meaning:
          'A mensagem de erro, do catálogo; presente, pinta o campo de erro.',
    ),
    (
      name: 'enabled',
      type: 'bool',
      byDefault: 'true',
      meaning: 'Se aceita entrada.',
    ),
    (
      name: 'onChanged',
      type: 'ValueChanged<String>?',
      byDefault: null,
      meaning: 'Chamado a cada mudança que a pessoa digita; cada tecla soa.',
    ),
    (
      name: 'onSubmitted',
      type: 'ValueChanged<String>?',
      byDefault: null,
      meaning: 'Chamado quando a tecla de ação do teclado é apertada.',
    ),
    (
      name: 'focusNode',
      type: 'FocusNode?',
      byDefault: null,
      meaning: 'O foco, quando a tela precisa comandá-lo. Sem ele, o campo cria o próprio.',
    ),
    (
      name: 'textInputAction',
      type: 'TextInputAction?',
      byDefault: null,
      meaning: 'A tecla de ação do teclado: enviar, procurar, próximo.',
    ),
    (
      name: 'keyboardType',
      type: 'TextInputType?',
      byDefault: null,
      meaning: 'O teclado virtual pedido: texto, número, e-mail.',
    ),
    (
      name: 'inputFormatters',
      type: 'List<TextInputFormatter>?',
      byDefault: null,
      meaning: 'Filtros e máscaras aplicados ao que é digitado.',
    ),
    (
      name: 'maxLength',
      type: 'int?',
      byDefault: null,
      meaning:
          'O teto de caracteres: a digitação para nele, em vez de o servidor '
          'recusar o texto depois.',
    ),
    (
      name: 'style',
      type: 'TextStyle?',
      byDefault: 'body',
      meaning: 'O estilo do texto digitado, vindo da tipografia do tema.',
    ),
    (
      name: 'textAlign',
      type: 'TextAlign',
      byDefault: 'start',
      meaning: 'O alinhamento do texto digitado.',
    ),
  ],
  code: '''
CajuiTextField(
  label: 'O que foi',
  hint: 'Ex.: Mercado do bairro',
  controller: description,
  error: form.descriptionError,
  textInputAction: TextInputAction.next,
  onChanged: form.setDescription,
)''',
  accessibility: const [
    'O rótulo fica sempre à vista e é o nome do campo para o leitor de tela.',
    'Por dentro é o campo de texto do sistema: seleção, colar e teclado virtual funcionam como em qualquer app.',
    'O alvo de toque tem pelo menos 48 de altura, mesmo com a fonte ampliada.',
    'O erro muda o contorno e aparece em texto embaixo: não depende só da cor.',
    'Quem usa precisa tirar o texto de erro do catálogo e limpá-lo quando a pessoa corrige.',
  ],
  rules: const [
    (
      good: 'Rótulo que diz o que escrever ("O que foi") e dica com exemplo.',
      bad:
          'Só a dica dentro do campo, que some ao digitar e leva o nome junto.',
    ),
    (
      good: 'Erro que diz como corrigir: "O dia precisa ficar entre 1 e 31".',
      bad: 'Erro que só acusa: "Valor inválido!".',
    ),
  ],
);
