import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/doc_rules.dart';
import 'package:gallery/src/shell/gallery_page.dart';
import 'package:gallery/src/shell/gallery_section.dart';
import 'package:gallery/src/shell/gallery_specimen.dart';
import 'package:gallery/src/shell/gallery_specimens.dart';

/// O padrão de formulário do Cajui: a ordem dos campos, o que é
/// obrigatório, o botão que diz o que falta e a pergunta antes de gravar
/// um valor fora do comum.
class FormsPatternPage extends StatelessWidget {
  /// Cria a página.
  const new({super.key});

  static void _nothing() {}

  @override
  Widget build(BuildContext context) => GalleryPage(
    title: 'Formulários',
    lead:
        'Lançar uma despesa pede só o valor. O resto o app completa ou a '
        'pessoa escolhe depois, e o botão de gravar sempre diz o que falta.',
    sections: [_order(), _missing, _check(), _rules],
  );

  static Widget _order() => GallerySection(
    title: 'A ordem dos campos',
    description:
        'A ordem da lembrança: quanto foi, o que foi, de que tipo, por '
        'onde saiu e quando. O "o quê" fica separado do "por onde": o '
        'cartão é forma de pagamento, nunca o que foi comprado.',
    child: _form(),
  );

  static const Widget _missing = GallerySection(
    title: 'O botão diz o que falta',
    description:
        'Em vez de ficar cinza e mudo, o botão desabilitado diz o '
        'primeiro campo que falta. Preenchido, volta a ser a ação.',
    child: GallerySpecimens(
      children: [
        GallerySpecimen(
          state: 'Sem valor',
          child: CajuiButton(label: 'Falta o valor', onPressed: null),
        ),
        GallerySpecimen(
          state: 'Sem data',
          child: CajuiButton(label: 'Falta a data', onPressed: null),
        ),
        GallerySpecimen(
          state: 'Pronto',
          child: CajuiButton(label: 'Lançar', onPressed: _nothing),
        ),
      ],
    ),
  );

  static Widget _check() => GallerySection(
    title: 'Confere antes de gravar',
    description:
        'Um valor dez vezes acima do normal da categoria não é recusado: '
        'ganha uma pergunta no lugar do botão. É o zero digitado a mais.',
    child: SizedBox(width: 380, child: _confirm()),
  );

  static const Widget _rules = GallerySection(
    title: 'Faça e evite',
    child: DocRules(
      rules: [
        (
          good: 'Peça só o que a regra exige e preencha o resto: a categoria sai do nome do lugar, a forma é a última usada.',
          bad: 'Marcar tudo como obrigatório e travar o botão até a pessoa escolher categoria e forma.',
        ),
        (
          good: 'Mostre o erro de campo embaixo do campo, e o de regra como aviso junto do botão, com a saída.',
          bad: 'Um balão que some sozinho depois de três segundos, antes de a pessoa ler.',
        ),
      ],
    ),
  );

  static Widget _form() => SizedBox(
    width: 380,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.lg,
      children: [
        CajuiAmountField(label: 'Valor', initialCents: 1250, onChanged: (_) {}),
        const CajuiTextField(
          label: 'O que foi',
          hint: 'Mercado, ônibus, farmácia',
        ),
        const CajuiSelectField(
          label: 'Categoria',
          value: 'Padaria',
          helper: 'Entra nos gastos variáveis do mês',
          onPressed: _nothing,
        ),
        const CajuiSelectField(
          label: 'Por onde foi pago',
          value: 'Pix',
          onPressed: _nothing,
        ),
      ],
    ),
  );

  static Widget _confirm() => CajuiNotice(
    what: 'Confere o valor: ${BrlFormatter.format(150000)}?',
    meaning:
        'Nessa categoria, o normal fica perto de '
        '${BrlFormatter.format(15000)}.',
    primaryAction: const CajuiNoticeAction(
      label: 'Está certo, salvar',
      onPressed: _nothing,
    ),
    secondaryAction: const CajuiNoticeAction(
      label: 'Corrigir o valor',
      onPressed: _nothing,
    ),
  );
}
