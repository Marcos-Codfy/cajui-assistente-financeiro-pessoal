import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// O campo com a lista embaixo: tocar abre as opções, escolher fecha e
/// escreve a escolha no campo. No app a lista vem numa folha.
class _CategoryPicker extends StatefulWidget {
  const new();

  @override
  State<_CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<_CategoryPicker> {
  static const _options = ['Mercado', 'Transporte', 'Farmácia', 'Lazer'];
  String? _chosen;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiSelectField(
          label: 'Categoria',
          value: _chosen,
          onPressed: () => setState(() => _open = !_open),
        ),
        if (_open)
          CajuiOptionList<String>(
            options: _options,
            labelOf: (option) => option,
            selected: _chosen,
            onSelected: (option) => setState(() {
              _chosen = option;
              _open = false;
            }),
          ),
      ],
    );
  }
}

/// O campo de escolha: uma opção de uma lista fechada, como a categoria.
final ComponentDoc selectFieldDoc = ComponentDoc(
  name: 'Campo de escolha',
  api: 'CajuiSelectField',
  summary:
      'Mostra a opção escolhida de uma lista fechada, ou nada: categoria, '
      'forma de pagamento, cartão. Tocar abre as opções, que vêm de '
      'CajuiOptionList, numa folha.',
  exampleWidth: 360,
  example: (_) => const _CategoryPicker(),
  useWhen: const [
    'Para escolher uma entre muitas opções: categoria, cartão, forma de pagamento.',
    'Quando o Cajui não tem palpite: o campo nasce vazio e pede a escolha.',
  ],
  avoidWhen: const [
    'Para duas a quatro opções curtas: use os chips (CajuiChip), à vista, sem abrir lista.',
    'Para texto livre: use o campo de texto (CajuiTextField).',
    'Para ligar e desligar: use o interruptor (CajuiSwitch).',
  ],
  variants: [
    (
      label: 'Escolhido',
      api: "value: 'Cartão Nubank'",
      builder: (_) => const CajuiSelectField(
        label: 'Por onde pagou',
        value: 'Cartão Nubank',
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Vazio, com texto próprio',
      api: "placeholder: 'Escolher a categoria'",
      builder: (_) => const CajuiSelectField(
        label: 'Categoria',
        placeholder: 'Escolher a categoria',
        helper: 'Não deu para saber pela foto.',
        onPressed: _nothing,
      ),
    ),
  ],
  states: [
    (
      label: 'Vazio',
      api: 'value: null',
      builder: (_) =>
          const CajuiSelectField(label: 'Categoria', onPressed: _nothing),
    ),
    (
      label: 'Com erro',
      api: "error: '…'",
      builder: (_) => const CajuiSelectField(
        label: 'Categoria',
        value: 'Lazer',
        error: 'O vale alimentação só paga alimentação, e "Lazer" está fora.',
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Desabilitado',
      api: 'onPressed: null',
      builder: (_) => const CajuiSelectField(
        label: 'Por onde pagou',
        value: 'Vale alimentação',
        onPressed: null,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O nome do campo, sempre visível.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Abre a lista de opções; abrir é de quem usa. Nulo desabilita o campo.',
    ),
    (
      name: 'value',
      type: 'String?',
      byDefault: null,
      meaning: 'O texto da opção escolhida. Nulo é o estado vazio.',
    ),
    (
      name: 'placeholder',
      type: 'String',
      byDefault: "'Escolher'",
      meaning: 'O que aparece quando nada foi escolhido.',
    ),
    (
      name: 'helper',
      type: 'String?',
      byDefault: null,
      meaning: 'Texto de apoio.',
    ),
    (
      name: 'error',
      type: 'String?',
      byDefault: null,
      meaning: 'A mensagem de erro, do catálogo.',
    ),
  ],
  code: '''
CajuiSelectField(
  label: 'Categoria',
  value: form.category?.name,
  onPressed: () => Navigator.of(context).push(
    CajuiSheetRoute<void>(
      builder: (_) => CajuiOptionList<Category>(
        options: categories,
        labelOf: (category) => category.name,
        selected: form.category,
        onSelected: form.setCategory,
      ),
    ),
  ),
)''',
  accessibility: const [
    'O leitor de tela ouve o nome e a escolha juntos: "Categoria: Mercado", ou "Categoria: nada escolhido".',
    'O campo é um controle só, alcançável por Tab e ativado com Enter ou Espaço.',
    'Na CajuiOptionList, a opção escolhida leva o visto e texto mais forte, e o leitor de tela a anuncia como selecionada.',
    'Quem usa precisa abrir as opções numa folha (CajuiSheetRoute), que leva o foco para a lista e o devolve ao fechar.',
  ],
  rules: const [
    (
      good: 'Sem palpite seguro, deixe o campo vazio e peça a escolha.',
      bad: 'Preencher com a primeira opção só para o campo não ficar vazio.',
    ),
    (
      good: 'Opções na ordem de uso: as mais lançadas primeiro.',
      bad: 'Uma lista longa sem ordem, que obriga a ler tudo.',
    ),
  ],
);
