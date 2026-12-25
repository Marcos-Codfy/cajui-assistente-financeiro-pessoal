import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('RN-1200 · as peças da resposta', () {
    test('cada peça volta igual depois da viagem', () {
      const pieces = <AnswerPiece>[
        BillsPiece(),
        ReportPiece(BudgetMonth(2026, 12)),
        SettingPiece(AppSetting.theme, 'escuro'),
        ScreenPiece(AppScreen.statement, itemId: 'card-ipe'),
        ScreenPiece(AppScreen.goals),
      ];
      for (final piece in pieces) {
        final back = AnswerPiece.read(piece.toJson());
        expect(back.runtimeType, piece.runtimeType);
        expect(back!.toJson(), piece.toJson());
      }
    });

    test('o que não se reconhece é ignorado, e nunca derruba a resposta', () {
      const wrong = <Object?>[
        null,
        'contas',
        {'tipo': 'foguete'},
        {'tipo': 'relatorio', 'mes': 'dezembro'},
        {'tipo': 'ajuste', 'ajuste': 'chave_de_acesso', 'valor': 'ligado'},
        {'tipo': 'ajuste', 'ajuste': 'tema', 'valor': 'ligado'},
        {'tipo': 'tela', 'tela': 'cofre'},
        // A fatura precisa dizer de qual cartão.
        {'tipo': 'tela', 'tela': 'fatura'},
      ];
      for (final json in wrong) {
        expect(AnswerPiece.read(json), isNull, reason: '$json');
      }
    });
  });
}
