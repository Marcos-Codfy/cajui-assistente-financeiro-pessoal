import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Um cartão como a carteira desenha: o cartão, o uso do mês que o domínio
/// calculou e as frases já prontas. A tela não faz conta nenhuma: a sobra
/// que desconta as contas do mês chega pronta em `usageText`.
typedef CardLine = ({
  CreditCard card,
  CardMonthUsage? usage,
  bool hasLimit,
  String usageText,
  CardAlert? alert,
});

/// O aviso de limite de um cartão (RN-1020): o que aconteceu e, quando
/// passou de 80%, quanto foi usado de quanto.
typedef CardAlert = ({String what, String? meaning});

/// Os estados da tela de cartões. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class CardsState {
  const new({required this.canRegister});

  /// Se dá para cadastrar cartão: a consulta pela web não grava.
  final bool canRegister;
}

/// Nenhum cartão cadastrado — ou o livro ainda abrindo, que dá no mesmo
/// para quem olha: a lista começa vazia e se enche quando ele chega.
final class CardsEmpty extends CardsState {
  /// Cria o estado vazio.
  const new({required super.canRegister});
}

/// A carteira, com um ou mais cartões.
final class CardsWallet extends CardsState {
  /// Cria a carteira com [lines], na ordem do cadastro.
  const new({required this.lines, required super.canRegister});

  /// Os cartões, cada um com o seu uso do mês.
  final List<CardLine> lines;
}
