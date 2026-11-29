import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Os grupos do que sai, com a cor e o ícone que o app dá a cada um: na
/// linha do Meu mês e na fatia do anel, o grupo se reconhece de relance.
enum MonthGroup {
  /// Aluguel, luz, internet.
  fixed('Contas fixas', 'Contas fixas', CajuiIconData.calendar),

  /// O que se repete todo mês, de serviço.
  subscription('Assinaturas', 'Assinaturas', CajuiIconData.repeat),

  /// Mercado, transporte, lazer.
  variable('Gastos do dia a dia', 'Dia a dia', CajuiIconData.wallet),

  /// As parcelas das dívidas cadastradas.
  debt('Parcelas de dívida', 'Dívidas', CajuiIconData.debt);

  new(this.title, this.slice, this.icon);

  /// O nome na lista do Meu mês.
  final String title;

  /// O nome curto, na fatia do anel.
  final String slice;

  /// O ícone no começo da linha.
  final CajuiIconData icon;

  /// A cor do grupo, do design system.
  Color colorIn(CajuiColors colors) => switch (this) {
    fixed => colors.data.fixed,
    subscription => colors.data.subscription,
    variable => colors.data.variable,
    debt => colors.data.debt,
  };
}
