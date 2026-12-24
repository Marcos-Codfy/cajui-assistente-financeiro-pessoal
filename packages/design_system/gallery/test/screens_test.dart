import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

import 'support/gallery_harness.dart';

String _brl(int cents) => BrlFormatter.format(cents);

/// O cartão de número chamado [label]: o nome também aparece sob o
/// carrossel, então só o texto não basta.
Finder _card(String label) => find.byWidgetPredicate(
  (widget) => widget is CajuiStatCard && widget.label == label,
  skipOffstage: false,
);

void main() {
  group('Painel', () {
    testWidgets('mostra os números do mês no carrossel e a Planilha do mês', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);

      expect(find.byType(CajuiCoverFlow), findsOneWidget);
      expect(find.text('Outubro'), findsOneWidget);
      expect(_card('Saldo'), findsOneWidget);
      expect(
        find.text('Entrou ${_brl(420000)} · saiu ${_brl(212300)}'),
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

    testWidgets('RN-1060 o saldo negativo muda de nome, sem julgamento', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Saldo negativo');

      final card = tester.widget<CajuiStatCard>(_card('Saldo negativo'));
      expect(card.cents, lessThan(0));
      expect(card.tone, CajuiAmountTone.shortfall);
      expect(card.glowing, isFalse);
      expect(find.textContaining('!'), findsNothing);
    });

    testWidgets('RN-1050 sem contas cadastradas, o número é só o saldo', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Primeiro uso');

      expect(_card('Saldo'), findsOneWidget);
      expect(find.text('Falta pagar'), findsNothing);
    });

    testWidgets('"Paguei" da próxima conta desconta do saldo, e "Desfazer" '
        'devolve', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);
      int balance() => tester.widget<CajuiStatCard>(_card('Saldo')).cents!;
      final before = balance();

      await scrollPhoneTo(tester, find.text('Paguei'));
      await tester.tap(find.text('Paguei'));
      await settle(tester);
      expect(balance(), before - 9990);

      await tester.tap(find.text('Desfazer'));
      await settle(tester);
      expect(balance(), before);
    });

    testWidgets('"Recebi" fica à esquerda e "Gastei" à direita', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);

      expect(
        tester.getCenter(find.text('Recebi')).dx,
        lessThan(tester.getCenter(find.text('Gastei')).dx),
      );
    });

    testWidgets('como no app: sincronização no alto, quatro portas em grade, '
        '"Gastei" e "Recebi" no pé', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);

      expect(find.text('Sincronizado às 14h32'), findsOneWidget);
      expect(find.text('Recebi'), findsOneWidget);
      for (final caption in const ['Foto', 'Galeria', 'Ajustes']) {
        expect(find.text(caption), findsWidgets);
      }
      expect(find.text('Primeiros passos'), findsNothing);
      await scrollPhoneTo(tester, find.text('Dívidas'));
      expect(find.byType(CajuiTile), findsNWidgets(4));
    });

    testWidgets('primeiro uso: "Saldo" e "Gastos" no carrossel e os primeiros '
        'passos, que se dispensam com "Agora não"', (tester) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Primeiro uso');

      final flow = tester.widget<CajuiCoverFlow>(find.byType(CajuiCoverFlow));
      expect(flow.pageLabels, ['Saldo', 'Gastos']);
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
      expect(_card('Saldo'), findsOneWidget);
      expect(variantLabels(tester), isNot(contains('Erro')));
    });

    testWidgets('a primeira página é sempre o saldo, mesmo negativo', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.home);
      await pickVariant(tester, 'Saldo negativo');

      final flow = tester.widget<CajuiCoverFlow>(find.byType(CajuiCoverFlow));
      expect(flow.pageLabels, ['Saldo', 'A pagar', 'Gastos', 'Vale']);
    });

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
