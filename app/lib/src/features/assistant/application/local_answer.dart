import 'package:api_contract/api_contract.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';

/// As perguntas de todo dia que o celular responde sozinho: quanto há de
/// saldo e quanto falta pagar (RN-1177).
///
/// O número já está no aparelho, e é o mesmo do Início. Mandar a frase ao
/// servidor só acrescentava espera, custo de IA e a chance de o texto sair
/// com outro valor; assim a resposta sai na hora, e sem internet também.
///
/// Só entra a frase que é **inteira** uma dessas perguntas. "Qual meu saldo
/// se eu comprar um tênis?" continua com a Juju.
abstract final class LocalAnswer {
  static const _courtesy =
      '(?:(?:oi|ola|ei|e|juju|por favor|me|diz|diga|fala|fale|ai) )*';
  static const _ending = '(?: (?:agora|hoje|juju|por favor|na conta|ai))*';

  static final _balance = RegExp(
    '^$_courtesy(?:(?:qual|quanto|como) (?:e |esta |ta |que e |que esta )?'
    '(?:o )?(?:meu )?saldo|(?:o )?(?:meu )?saldo|'
    'quanto (?:eu )?(?:ainda )?tenho(?: de saldo)?|'
    'quanto (?:que )?tem na (?:minha )?conta)'
    '$_ending\$',
  );

  static final _toPay = RegExp(
    '^$_courtesy(?:o que|quanto|quais contas|quais) (?:que )?(?:eu )?'
    '(?:ainda )?(?:falta|faltam|tenho|devo)(?: eu)?(?: para| pra| a| de)? '
    '(?:pagar|contas a pagar)(?: (?:este|esse|neste|nesse) mes)?'
    '$_ending\$',
  );

  /// A resposta para [question] com os números de [finances] em [today], ou
  /// nulo quando a pergunta não é uma destas.
  static String? of(String question, Finances? finances, LocalDate today) {
    if (finances == null) return null;
    final asked = _plain(question);
    if (_balance.hasMatch(asked)) return _balanceOf(finances.moneyOn(today));
    if (_toPay.hasMatch(asked)) return _toPayOf(finances.moneyOn(today));
    return null;
  }

  /// O texto ao lado da lista desenhada: sem valor, porque o cartão muda a
  /// cada "Paguei" e a frase ficaria velha (RN-1201).
  static const shown =
      'Estas são as contas em aberto. Quando pagar uma, toque em Paguei.';

  /// O que o app desenha junto da resposta a [question]: as contas, com o
  /// "Paguei" em cada uma, quando a pergunta é o que falta pagar (RN-1201).
  static List<AnswerPiece> piecesFor(String question) => [
    if (_toPay.hasMatch(_plain(question))) const BillsPiece(),
  ];

  static String _balanceOf(MoneyNow money) {
    final balance = money.balance.amount;
    final now = balance.isNegative
        ? 'Seu saldo está negativo em ${_brl(-balance)}.'
        : 'Seu saldo é de ${_brl(balance)}.';
    if (!money.toPay.isPositive) return '$now Não falta pagar nada este mês.';
    return '$now Ainda falta pagar ${_brl(money.toPay)}, e isso não foi '
        'descontado.';
  }

  static String _toPayOf(MoneyNow money) {
    if (!money.toPay.isPositive) return 'Não falta pagar nada este mês.';
    final open = money.open;
    final names = [
      for (final item in open.take(_named)) '${item.name}, ${_brl(item.open)}',
    ];
    final rest = open.length - names.length;
    final tail = switch (rest) {
      0 => '',
      1 => ' E mais uma conta.',
      _ => ' E mais $rest contas.',
    };
    return 'Falta pagar ${_brl(money.toPay)}. ${names.join('; ')}.$tail';
  }

  // Três nomes cabem numa fala; a lista inteira está em Meu mês.
  static const _named = 3;

  static String _brl(Money amount) => BrlFormatter.format(amount.cents);

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
    'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c', //
  };

  static String _plain(String text) => text
      .toLowerCase()
      .split('')
      .map((char) => _accents[char] ?? char)
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}
