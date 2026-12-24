/// O que o design system pede ao mundo físico quando algo acontece: um som,
/// uma vibração, ou nada.
///
/// Os componentes só conhecem esta interface. Quem decide se há som, qual é,
/// e se o aparelho está no silencioso é a implementação — o que deixa o som
/// desligado por padrão sem nenhum componente precisar saber disso.
abstract interface class CajuiFeedback {
  /// Toque num botão de ação.
  void tap();

  /// Toque num card, numa linha de lista ou numa opção: o pop, mais leve que
  /// o clique do botão.
  void cardTapped();

  /// Uma tecla digitada num campo do Cajui.
  void keyTyped();

  /// Uma chave mudou de posição.
  void toggle({required bool on});

  /// Uma folha ou um aviso abriu.
  void open();

  /// Algo foi salvo: lançamento, ajuste, regra aprendida.
  void saved();

  /// Um aviso que pede atenção. É uma nota grave e macia: não existe som de
  /// erro no Cajui.
  void notice();

  /// Uma conquista: dívida quitada, o mês que fechou no positivo.
  void achievement();

  /// Um lançamento acabou de entrar: a semente caindo.
  void entrySaved();

  /// Algo foi desfeito a pedido de quem usa: a folha.
  void undone();

  /// Um carrossel encaixou numa página nova: o pop do card.
  void pageTurned();

  /// Um passo a mais num controle que está sendo segurado, como o número do
  /// contador correndo. Só se sente: som a cada passo viraria metralhadora.
  void stepped();

  /// A vez mudou na conversa por voz: o microfone abriu, a pergunta foi
  /// ouvida, ou a Juju começou a falar. É só um toque na mão, sem som: um pop
  /// ali competia com a fala e podia entrar no microfone aberto.
  void voiceTurn();
}
