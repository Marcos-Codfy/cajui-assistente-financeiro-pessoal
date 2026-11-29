import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _typed(int _) {}

/// O campo de valor: o primeiro e o maior campo da tela de lançar.
final ComponentDoc amountFieldDoc = ComponentDoc(
  name: 'Campo de valor',
  api: 'CajuiAmountField',
  summary:
      'Onde a pessoa digita quanto gastou ou recebeu. A máscara põe a '
      'vírgula sozinha e o campo entrega centavos inteiros; o botão "Somar '
      'outro valor" junta parcelas da mesma compra.',
  exampleWidth: 360,
  example: (_) => const CajuiAmountField(
    label: 'Gastei',
    helper: r'Sobra do mês depois: R$ 182,40',
    onChanged: _typed,
  ),
  useWhen: const [
    'Para todo valor em reais que a pessoa digita: gasto, renda do mês, limite do cartão.',
    'Como primeiro campo da tela de lançar, com o efeito do valor no texto de apoio.',
  ],
  avoidWhen: const [
    'Para mostrar um valor sem editar: use o texto de valor (CajuiAmountText).',
    'Para números que não são dinheiro, como o dia de fechamento: use o campo de texto (CajuiTextField) com teclado numérico.',
  ],
  variants: [
    (
      label: 'Começando com um valor',
      api: 'initialCents: 450000',
      builder: (_) => const CajuiAmountField(
        label: 'Renda do mês',
        initialCents: 450000,
        onChanged: _typed,
      ),
    ),
    (
      label: 'Com o efeito no apoio',
      api: "helper: 'Sobra do mês depois: …'",
      builder: (_) => const CajuiAmountField(
        label: 'Mercado',
        initialCents: 3840,
        helper: r'Sobra do mês depois: R$ 144,00',
        onChanged: _typed,
      ),
    ),
  ],
  states: [
    (
      label: 'Vazio',
      api: 'initialCents: 0',
      builder: (_) =>
          const CajuiAmountField(label: 'Gastei', onChanged: _typed),
    ),
    (
      label: 'Com erro, vindo do catálogo',
      api: "error: 'Digite um valor maior que zero.'",
      builder: (_) => const CajuiAmountField(
        label: 'Gastei',
        error: 'Digite um valor maior que zero.',
        onChanged: _typed,
      ),
    ),
    (
      label: 'Desabilitado, sem o botão de somar',
      api: 'enabled: false',
      builder: (_) => const CajuiAmountField(
        label: 'Limite do cartão',
        initialCents: 200000,
        enabled: false,
        onChanged: _typed,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O nome do campo: "Gastei", "Renda do mês".',
    ),
    (
      name: 'onChanged',
      type: 'ValueChanged<int>',
      byDefault: null,
      meaning: 'Chamado com o valor em centavos a cada dígito; somando, com o total.',
    ),
    (
      name: 'initialCents',
      type: 'int',
      byDefault: '0',
      meaning: 'O valor inicial, em centavos: 3840 aparece como 38,40.',
    ),
    (
      name: 'helper',
      type: 'String?',
      byDefault: null,
      meaning:
          r'O efeito do valor, como "Sobra do mês depois: R$ 144,87". Somando, dá '
          r'lugar ao total: "= R$ 47,00".',
    ),
    (
      name: 'error',
      type: 'String?',
      byDefault: null,
      meaning: 'A mensagem de erro, do catálogo.',
    ),
    (
      name: 'enabled',
      type: 'bool',
      byDefault: 'true',
      meaning: 'Se aceita entrada. Desabilitado, esconde o botão de somar.',
    ),
  ],
  code: r'''
CajuiAmountField(
  label: 'Gastei',
  helper: 'Sobra do mês depois: ${BrlFormatter.format(left)}',
  error: form.amountError,
  onChanged: form.setCents,
)''',
  accessibility: const [
    'O rótulo fica sempre à vista e é o nome do campo para o leitor de tela.',
    'Abre o teclado numérico, e a vírgula entra sozinha: não há separador para acertar.',
    'O valor usa o estilo de valor em destaque, o maior texto da tela de lançar.',
    'Somando, o total aparece em texto, e não só no valor final.',
    'Quem usa precisa guardar centavos inteiros, nunca o texto do campo, e tirar o erro do catálogo.',
  ],
  rules: const [
    (
      good: r'Use o apoio para o efeito do valor: "Sobra do mês depois: R$ 144,00".',
      bad: 'Repetir no apoio o que o rótulo já diz: "Digite o valor".',
    ),
    (
      good: 'Guarde e some em centavos inteiros, como o campo entrega.',
      bad: 'Converter o texto do campo em double para fazer conta.',
    ),
  ],
);
