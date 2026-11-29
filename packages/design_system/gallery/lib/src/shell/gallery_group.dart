/// Os grupos do menu da gallery, na ordem em que aparecem.
///
/// É a ordem dos design systems de empresa (Material, Carbon, Polaris):
/// primeiro como usar, depois os fundamentos de que tudo é feito, as peças
/// prontas, os padrões que combinam as peças, e por fim o app montado com
/// elas. Quem chega frio encontra o app logo na Visão geral, que o mostra.
enum GalleryGroup {
  /// A porta de entrada e como usar.
  start('Comece aqui'),

  /// Cor, tipo, espaço, ícones, movimento e som.
  foundations('Fundamentos'),

  /// Os componentes, um por página.
  components('Componentes'),

  /// Como as peças se combinam: estados, conversa, profundidade e troca de
  /// tela.
  patterns('Padrões'),

  /// As telas do app, em todos os estados.
  app('Telas do app');

  new(this.title);

  /// O nome do grupo no menu.
  final String title;
}
