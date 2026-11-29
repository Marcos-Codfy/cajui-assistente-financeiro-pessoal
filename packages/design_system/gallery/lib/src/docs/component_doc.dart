import 'package:flutter/widgets.dart';

/// Um exemplo desenhado na página do componente: o nome do caso e o
/// componente montado nele. `api` é o trecho de código que o produz.
typedef DocSpecimen = ({String label, WidgetBuilder builder, String? api});

/// Uma propriedade do componente, como na tabela de propriedades dos
/// design systems de empresa: nome, tipo, padrão e para que serve.
typedef DocProp = ({
  String name,
  String type,
  String? byDefault,
  String meaning,
});

/// Uma regra em par: o certo e o errado, com o porquê no certo.
typedef DocRule = ({String good, String bad});

/// A documentação de um componente do design system, no formato que as
/// empresas usam (Material, Carbon, Polaris): o que é, quando usar, o
/// exemplo vivo, as variações, os estados, as propriedades, o código, a
/// acessibilidade e o que fazer e evitar.
///
/// É dado, e não tela: a página é uma só (`ComponentDocPage`) e desenha
/// qualquer componente igual. Assim todas as páginas de componente têm a
/// mesma ordem, e quem aprendeu a ler uma lê todas.
@immutable
final class ComponentDoc {
  /// Cria a documentação do componente [name], a classe [api].
  const new({
    required this.name,
    required this.api,
    required this.summary,
    required this.example,
    required this.props,
    required this.code,
    this.useWhen = const [],
    this.avoidWhen = const [],
    this.variants = const [],
    this.states = const [],
    this.accessibility = const [],
    this.rules = const [],
    this.exampleWidth,
  });

  /// O nome em português, o mesmo do menu: "Botão".
  final String name;

  /// A classe no código: `CajuiButton`.
  final String api;

  /// Uma ou duas frases: o que o componente é e o que resolve.
  final String summary;

  /// O exemplo vivo, no alto da página: dá para tocar, passar o mouse e
  /// navegar com Tab.
  final WidgetBuilder example;

  /// A largura do exemplo vivo; sem ela, ocupa a da página.
  final double? exampleWidth;

  /// Quando usar.
  final List<String> useWhen;

  /// Quando não usar, e o que usar no lugar.
  final List<String> avoidWhen;

  /// As variações de aparência ou de tamanho.
  final List<DocSpecimen> variants;

  /// Os estados: padrão, desabilitado, carregando, com erro…
  final List<DocSpecimen> states;

  /// As propriedades públicas do construtor.
  final List<DocProp> props;

  /// O uso mais comum, em Dart, pronto para copiar.
  final String code;

  /// O que o componente já faz pela acessibilidade, e o que quem usa ainda
  /// precisa fazer.
  final List<String> accessibility;

  /// Faça e evite.
  final List<DocRule> rules;
}
