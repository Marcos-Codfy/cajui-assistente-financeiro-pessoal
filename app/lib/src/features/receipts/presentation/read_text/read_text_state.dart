import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados da tela "Ver o que foi lido" (RN-735). Por ora há um só: o
/// texto já chega lido. Continua selado para a tela fazer `switch`
/// exaustivo quando surgir outro (ADR-002).
@immutable
sealed class ReadTextState {
  const new();
}

/// O texto pronto para mostrar: arrumado em linhas e, ao lado, como sai do
/// aparelho, com os dados pessoais trocados por marcadores.
final class ReadTextReady extends ReadTextState {
  /// Cria o estado com os textos prontos.
  const new({
    required this.text,
    required this.readable,
    required this.redacted,
    this.proposal,
  });

  /// O texto extraído, como chegou: é dele que se contam as linhas.
  final String text;

  /// O texto arrumado em linhas, porque cupom achatado pelo OCR não se lê.
  final String readable;

  /// O mesmo texto arrumado, com nome, CPF, conta e chave Pix mascarados.
  final String redacted;

  /// O que as regras entenderam do texto, ou `null` quando só há o texto.
  final EntryProposal? proposal;
}
