import 'package:flutter/foundation.dart';

/// Um dado da ficha: o nome, o que já se sabe e se falta.
@immutable
final class CajuiFillField {
  /// Cria o campo. Sem [value], ele está vazio; com [isMissing], a ficha
  /// espera por ele.
  const new({
    required this.id,
    required this.label,
    this.value,
    this.isMissing = false,
    this.isWide = false,
    this.canEdit = true,
  });

  /// Quem é o campo, para quem recebe o toque.
  final String id;

  /// O nome escrito: "Vencimento".
  final String label;

  /// O que já se sabe, pronto para ler: "dia 10".
  final String? value;

  /// Se falta e é preciso: ganha o contorno de destaque.
  final bool isMissing;

  /// Se ocupa a linha inteira: nome de compra não cabe em meia ficha.
  final bool isWide;

  /// Se um toque o corrige. Um valor calculado só se lê.
  final bool canEdit;

  @override
  bool operator ==(Object other) =>
      other is CajuiFillField &&
      other.id == id &&
      other.label == label &&
      other.value == value &&
      other.isMissing == isMissing &&
      other.isWide == isWide &&
      other.canEdit == canEdit;

  @override
  int get hashCode => Object.hash(id, label, value, isMissing, isWide, canEdit);
}
