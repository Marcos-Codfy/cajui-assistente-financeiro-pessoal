import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

import 'support/gallery_harness.dart';

void main() {
  group('Comprovante igual ao app', () {
    testWidgets('a conferência tem os campos e as legendas do formulário', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.capture);

      expect(anywhere('Conferir comprovante'), findsOneWidget);
      for (final text in [
        'Valor',
        'O que foi',
        'Categoria',
        'Entra nos gastos variáveis do mês',
        'Por onde foi pago',
        'Dividir pagamento',
        'Quando foi',
        'Pode ser também:',
        'Ver o que foi lido',
        'Conferir depois',
      ]) {
        expect(anywhere(text), findsWidgets, reason: text);
      }
      expect(anywhere('Fotografando'), findsNothing);
    });

    testWidgets('sem valor, o botão diz o que falta e não lança', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.capture);
      await pickVariant(tester, 'Sem valor');

      final button = tester.widget<CajuiButton>(
        find.widgetWithText(CajuiButton, 'Falta o valor', skipOffstage: false),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('RN-221 o repetido é aviso com saída nos dois sentidos', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.capture);
      await pickVariant(tester, 'Parece repetido');

      expect(
        anywhere(
          'Já existe um lançamento de ${BrlFormatter.format(850)} em '
          'Padaria Central, hoje.',
        ),
        findsOneWidget,
      );
      expect(anywhere('É o mesmo — não lançar'), findsOneWidget);
      expect(anywhere('É outro — lançar'), findsOneWidget);
    });

    testWidgets('a leitura não tem botão, e o erro mostra o código embaixo', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.capture);
      await pickVariant(tester, 'Lendo');
      expect(anywhere('Lendo o comprovante.'), findsOneWidget);
      expect(anywhere('página 2 de 4'), findsOneWidget);
      expect(anywhere('e mais 2 na fila'.toUpperCase()), findsOneWidget);
      expect(find.byType(CajuiButton), findsNothing);

      await pickVariant(tester, 'Leitura demorada');
      expect(
        anywhere(
          'Não consegui ler esta página a tempo. O comprovante está '
          'guardado.',
        ),
        findsOneWidget,
      );
      expect(anywhere('Código E-CAPT-07'), findsOneWidget);
    });
  });

  group('Juju igual ao app', () {
    testWidgets('"Desfazer" vira "Desfeito" e não desfaz duas vezes', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);

      expect(anywhere('Ver no Meu mês'), findsOneWidget);
      await tapVisible(tester, anywhere('Desfazer'));
      final undone = tester.widget<CajuiButton>(
        find.widgetWithText(CajuiButton, 'Desfeito', skipOffstage: false),
      );
      expect(undone.onPressed, isNull);
    });

    testWidgets('resposta que pergunta ganha "Pode" e "Não"', (tester) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Pergunta de volta');

      expect(chipAnywhere('Pode'), findsOneWidget);
      expect(chipAnywhere('Não'), findsOneWidget);
    });

    testWidgets('E-AI-03 não tem botão; E-AI-01 só "Perguntar de novo"', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Tokens esgotados');
      expect(anywhere('Rever o teto'), findsNothing);
      expect(anywhere('Ver o consumo'), findsNothing);

      await pickVariant(tester, 'IA fora do ar');
      expect(anywhere('Perguntar de novo'), findsOneWidget);
      expect(anywhere('Lançar pela conferência'), findsOneWidget);
    });

    testWidgets('RN-1113 "Corrigir" vira fala de quem usa e pergunta a '
        'categoria de cada compra', (tester) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Extrato pela Juju');
      await tapVisible(tester, chipAnywhere('Cartão Pequi'));
      await tapVisible(tester, anywhere('Lançar'));
      expect(find.text('Pode lançar (60)'), findsOneWidget);

      await tapVisible(tester, anywhere('Corrigir'));
      expect(anywhere('Corrigir'), findsOneWidget);
      expect(find.text('Pode lançar (48)'), findsOneWidget);
      expect(
        anywhere(
          'Assaí, ${BrlFormatter.format(31240)}, em 02/10. Qual é a '
          'categoria?',
        ),
        findsOneWidget,
      );

      await tapVisible(tester, chipAnywhere('Outra'));
      expect(chipAnywhere('Farmácia'), findsOneWidget);
      await tapVisible(tester, chipAnywhere('Mercado'));
      expect(find.text('Pode lançar (49)'), findsOneWidget);
    });
  });
}
