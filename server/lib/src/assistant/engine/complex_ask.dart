/// Diz, sem IA, se um pedido é dos complexos: análise ou configuração
/// (RN-1210).
///
/// É a primeira escolha do modo Inteligente, e não precisa acertar sempre: se
/// a pergunta parecer simples e não for, a troca acontece no meio do caminho.
/// Por isso, na dúvida, fica o modelo rápido.
abstract final class ComplexAsk {
  /// Acima disto, a mensagem costuma trazer uma situação inteira para pensar.
  static const _long = 220;

  /// Pede opinião, conselho ou ajuda para decidir.
  static final _advice = RegExp(
    r'\b(?:o que|oq|que) (?:voce|vc|tu) (?:acha|faria|sugere|recomenda)\b'
    r'|\b(?:conselhos?|opiniao|dicas?|sugestao|sugestoes|estrategia)\b'
    r'|\bme (?:ajud[ae]|orient[ae])\b'
    r'|\bo que (?:eu )?(?:faco|devo fazer|posso fazer)\b'
    r'|\bvale (?:mais )?a pena\b|\b(?:e|seria) melhor\b|\bcompensa\b'
    r'|\b(?:posso|consigo|da para|da pra) (?:comprar|parcelar|gastar)\b',
  );

  /// Pede para entender, comparar ou planejar.
  static final _thinking = RegExp(
    r'\b(?:analis|avali|compar|planej|projec|simul|prioriz|explic|detalh)\w*'
    r'|\bplano (?:para|pra|de acao|de pagamento)\b|\bdiagnostico\b'
    r'|\bpor ?que\b|\bpq\b|\b(?:quero|nao) entend\w+'
    r'|\bcom calma\b|\bpens[ae] (?:bem|melhor)\b'
    r'|\brelatorio\b|\bfechamento do mes\b'
    r'|\bmais (?:do )?que (?:no )?mes\b|\bem relacao ao?\b',
  );

  /// Pergunta como vai o dinheiro, ou como melhorar.
  static final _health = RegExp(
    r'\bcomo (?:e que )?(?:eu )?(?:estou|to|ando|vou)\b'
    r'|\bcomo (?:foi|esta|ta|vai|anda) (?:o |a )?(?:meu |minha )?'
    r'(?:mes|semana|ano|vida|situacao)\b'
    r'|\bcomo (?:eu )?(?:posso|faco|consigo|economiz\w+|junt\w+|quit\w+'
    r'|organiz\w+|sair|saio)\b'
    r'|\b(?:economizar|me organizar|sair das? dividas?)\b'
    r'|\bonde (?:eu )?(?:estou|to|ando|mais) gast\w+',
  );

  static const _change =
      '(?:cadastr|adicion|coloc|coloqu|inclu|mud|troc|troqu|alter|corrig|apag'
      '|exclu|remov|edit|atualiz|renome|configur|ajust|aument|diminu|reduz)'
      r'\w*|cri[ae]r?|bot[ae]r?';

  /// Mexe no cadastro: cartão, dívida, conta fixa, salário, meta. São vários
  /// campos ligados, e um errado estraga todos os meses seguintes. "No
  /// cartão" é por onde se pagou, e não o cartão a configurar.
  static final _registry = RegExp(
    '\\b(?:$_change)\\b.*'
    r'(?:(?<!\bno )(?<!\bpelo )\bcart(?:ao|oes)|\bdividas?|\bemprestimos?'
    r'|\bconta fixa|\bcontas (?:fixas|do mes)|\bnova conta|\bconta nova'
    r'|\bminhas contas|\b(?:meu|o) plano|\bsalarios?|\bmetas?|\blimites?'
    r'|\bvencimentos?|\bfechamento|\bdizimo|\bparcelamentos?)\b',
  );

  /// Mexe nos ajustes do app.
  static final _settings = RegExp(
    '\\b(?:$_change'
    r'|deix[ae]r?|(?:des)?lig\w+|(?:des)?ativ\w+|tir[ae]r?|us[ae]r?)\b.*'
    r'\b(?:app|tema|escuro|claro|sons?|vibracao|lembretes?|orbe|modo|modelo'
    r'|ajustes?|configurac\w+|notificac\w+)\b',
  );

  static final _followUp = RegExp(
    '^(?:e|mas|entao|mais|como assim|continua|continue)'
    r'\b',
  );

  /// Pedido de gravar: por mais que siga uma análise, é tarefa simples.
  static final _task = RegExp(
    r'\b(?:gastei|paguei|comprei|recebi|guardei|lanc[ae]|cadastr[ae]|apag[ae]'
    r'|anot[ae]|corrig[ei]|desfaz|cancel[ae])\b',
  );

  /// Se [question] é complexa. A continuação ("e se eu esperar?") segue o
  /// que era a pergunta de antes, [previous].
  static bool isIn(String question, {String? previous}) {
    if (question.length > _long) return true;
    final words = _plain(question);
    if (_asks(words)) return true;
    return previous != null &&
        _followUp.hasMatch(words) &&
        !_task.hasMatch(words) &&
        isIn(previous);
  }

  static bool _asks(String words) =>
      _advice.hasMatch(words) ||
      _thinking.hasMatch(words) ||
      _health.hasMatch(words) ||
      _registry.hasMatch(words) ||
      _settings.hasMatch(words);

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
    'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c', //
  };

  /// Sem caixa, acento nem pontuação: a fala chega sem eles, e quem digita
  /// com pressa também os esquece.
  static String _plain(String text) => text
      .toLowerCase()
      .split('')
      .map((char) => _accents[char] ?? char)
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}
