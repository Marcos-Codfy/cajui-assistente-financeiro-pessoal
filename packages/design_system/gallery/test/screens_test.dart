import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

import 'support/gallery_harness.dart';

void main() {
  group('Painel', () {
    testWidgets('mostra os números do mês no carrossel e a Planilha do mês', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);

      expect(find.byType(CajuiCoverFlow), findsOneWidget);
      expect(find.text('Outubro'), findsOneWidget);
      expect(find.text('Meu saldo'), findsOneWidget);
      expect(
        find.text(
          'O que há na conta hoje. Conta só sai daqui quando você paga.',
        ),
        findsOneWidget,
      );

      // A planilha mora no "Mais", fechado ao abrir, como no app.
      await scrollPhoneTo(tester, find.text('Mais'));
      await tester.tap(find.text('Mais'));
      await settle(tester);
      await scrollPhoneTo(tester, find.text('Planilha do mês'));
      expect(
        find.text('Leva outubro para o Excel ou o Planilhas Google'),
        findsOneWidget,
      );
      expect(find.text('Gastei'), findsOneWidget);
    });

    testWidgets('o mês que não fecha diz quanto falta, sem julgamento', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Saldo não cobre as contas');

      expect(find.text('Faltam para pagar tudo'), findsOneWidget);
      expect(
        find.text('O saldo de hoje não cobre as contas em aberto.'),
        findsOneWidget,
      );
      expect(find.textContaining('!'), findsNothing);
    });

    testWidgets('RN-1050 sem contas cadastradas, o número é só o saldo', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Primeiro uso');

      expect(find.text('Meu saldo'), findsOneWidget);
      expect(find.text('Falta pagar'), findsNothing);
    });

    testWidgets('como no app: sincronização no alto, quatro portas em grade, '
        '"Gastei" e "Recebi" no pé', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);

      expect(find.text('Sincronizado às 14h32'), findsOneWidget);
      expect(find.text('Recebi'), findsOneWidget);
      expect(find.byType(CajuiTile), findsNWidgets(4));
      expect(find.text('Primeiros passos'), findsNothing);
      for (final caption in const ['Foto', 'Galeria', 'Ajustes']) {
        expect(find.text(caption), findsWidgets);
      }
    });

    testWidgets('primeiro uso: só "Saldo" no carrossel e os primeiros '
        'passos, que se dispensam com "Agora não"', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Primeiro uso');

      final flow = tester.widget<CajuiCoverFlow>(find.byType(CajuiCoverFlow));
      expect(flow.pageLabels, ['Saldo']);
      await scrollPhoneTo(tester, find.text('Primeiros passos'));
      expect(find.text('Cadastre os nomes da casa'), findsOneWidget);
      expect(find.text('Agora não'), findsOneWidget);
    });

    testWidgets('sem rede, os números ficam e só a linha do alto avisa', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Sem rede');

      expect(
        find.text(
          'Sem conexão com o servidor · atualizado às 14h32 · o que você '
          'lançar sobe depois',
        ),
        findsOneWidget,
      );
      expect(find.text('Meu saldo'), findsOneWidget);
      expect(variantLabels(tester), isNot(contains('Erro')));
    });

    testWidgets(
      'a primeira página é sempre o saldo, mesmo quando ele não cobre as '
      'contas',
      (tester) async {
        await openGallery(tester, page: GalleryDestination.home);
        await pickVariant(tester, 'Saldo não cobre as contas');

        final flow = tester.widget<CajuiCoverFlow>(find.byType(CajuiCoverFlow));
        expect(flow.pageLabels, ['Saldo', 'A pagar', 'Depois', 'Vale']);
      },
    );

    testWidgets('a consulta pela web não lança nem fotografa', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Consulta pela web');

      expect(find.text('Gastei'), findsNothing);
      expect(find.bySemanticsLabel('Fotografar comprovante'), findsNothing);
      expect(find.bySemanticsLabel('Ajustes'), findsOneWidget);
    });
  });

  group('Juju', () {
    testWidgets('abre com o mês de relance e as sugestões do app', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);

      expect(
        find.text(
          'SALDO ${BrlFormatter.format(207700)} · FALTA PAGAR '
          '${BrlFormatter.format(77180)}',
        ),
        findsOneWidget,
      );
      expect(find.text('Juju'), findsWidgets);

      await pickVariant(tester, 'Primeira conversa');
      expect(find.text('Oi, eu sou a Juju'), findsOneWidget);
      for (final suggestion in const [
        'O que falta pagar?',
        'Paguei Internet',
        'Quanto eu tenho agora?',
      ]) {
        expect(find.widgetWithText(CajuiChip, suggestion), findsOneWidget);
      }
    });

    testWidgets('RN-1113 a RN-1119 o extrato é conferido, lançado e desfeito', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Extrato pela Juju');
      expect(find.text('Pode lançar (57)'), findsOneWidget);
      await _openBlock(tester);
      expect(
        find.textContaining('Assaí, Atacadão, Carrefour', skipOffstage: false),
        findsOneWidget,
      );

      await tapVisible(tester, anywhere('Ver as linhas'));
      expect(anywhere('02/10 · Assaí'), findsOneWidget);
      expect(anywhere('Esconder as linhas'), findsOneWidget);

      await tapVisible(tester, anywhere('Confere'));
      await tapVisible(tester, chipAnywhere('Alguém da casa'));
      await tapVisible(tester, chipAnywhere('Padaria'));
      expect(find.text('Pode lançar (58)'), findsOneWidget);
      // O "Confere" do que já estava; o primeiro virou fala de quem usa.
      await tapVisible(tester, anywhere('Confere').last);
      expect(
        anywhere('Tudo conferido: 58 lançamentos prontos para entrar.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Pode lançar (58)'));
      await settle(tester);
      expect(
        find.textContaining('Lancei 58 lançamentos.', skipOffstage: false),
        findsOneWidget,
      );

      await tapVisible(tester, anywhere('Desfazer tudo'));
      expect(anywhere('Desfiz os 58 lançamentos.'), findsOneWidget);
      // Vira fala de quem usa, como no app; o botão sai.
      expect(
        find.widgetWithText(CajuiButton, 'Desfazer tudo', skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Pode lançar (58)'), findsOneWidget);
    });

    testWidgets('RN-1114 o Pix que vira gasto ganha a pergunta da categoria '
        'dele', (tester) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Extrato pela Juju');
      await _openBlock(tester);

      await tapVisible(tester, anywhere('Confere'));
      await tapVisible(tester, chipAnywhere('É um gasto'));
      expect(find.text('Pode lançar (57)'), findsOneWidget);
      await tapVisible(tester, chipAnywhere('Transporte'));
      await tapVisible(tester, chipAnywhere('Padaria'));

      expect(find.text('Pode lançar (59)'), findsOneWidget);
    });

    testWidgets('RN-1115 conferir depois não lança nada e fecha a conversa', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Extrato pela Juju');
      await _openBlock(tester);
      await tapVisible(tester, anywhere('Confere'));
      await tapVisible(tester, chipAnywhere('Alguém da casa'));

      await tester.tap(find.text('Conferir depois'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Lancei', skipOffstage: false), findsNothing);
      expect(chipAnywhere('Alguém da casa'), findsNothing);
      expect(find.text('Pode lançar (57)'), findsOneWidget);
    });

    testWidgets('o extrato lançado abre no fim, com o Desfazer tudo à vista', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.assistant);
      await pickVariant(tester, 'Extrato lançado');
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Lancei 58 lançamentos.', skipOffstage: false),
        findsOneWidget,
      );
      // Abriu no fim: o "Desfazer tudo" está à vista, sem rolar.
      expect(find.text('Desfazer tudo'), findsOneWidget);
      expect(find.text('Pronto'), findsOneWidget);
    });
  });
}

/// O cartão e as parcelas vêm antes dos blocos, como no app: mudam o que os
/// blocos dizem.
Future<void> _openBlock(WidgetTester tester) async {
  await tapVisible(tester, chipAnywhere('Cartão Pequi'));
  await tapVisible(tester, anywhere('Não lançar'));
}
