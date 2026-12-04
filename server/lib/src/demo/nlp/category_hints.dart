/// Palavras do dia a dia que apontam para cada categoria padrão, sem
/// acento. Uma categoria criada pela pessoa entra pelo próprio nome.
///
/// Prefixo vale ("atacad" pega "atacadão" e "atacadista"), e o espaço no fim
/// pede a palavra inteira ("bar " não pega "barato"; "gas " não pega
/// "gastei"). O "99" do aplicativo de corrida ficou de fora: ele se
/// confunde com valor ("gastei 99 no mercado"). Nome de loja que não
/// está aqui pode entrar pela parecença com uma pista ("drogasil" e
/// "drogaria").
abstract final class CategoryHints {
  /// As pistas de cada categoria, pelo id.
  static const byId = <String, List<String>>{
    'groceries': [
      'supermercado', 'mercado', 'atacad', 'assai', 'carrefour', //
      'mercearia', 'compras do mes', //
    ],
    'street-market': ['feira'],
    'butcher': ['acougue', 'carne', 'frango', 'linguica'],
    'bakery': ['padaria', 'pao ', 'paes', 'pao de queijo'],
    'produce': ['hortifruti', 'sacolao', 'verdura', 'fruta', 'legume'],
    'eating-out': [
      'restaurante', 'lanche', 'ifood', 'pizza', 'hamburguer', 'almoco', //
      'jantar', 'delivery', 'sorvete', 'acai', 'lanchonete', 'marmita', //
      'pastel', 'churrasco', 'mcdonalds', 'burger', //
    ],
    'transport': [
      'uber', 'onibus', 'gasolina', 'combustivel', 'posto', 'taxi', //
      'estacionamento', 'metro', 'passagem', 'pedagio', 'mototaxi', //
    ],
    'health': [
      'farmacia', 'remedio', 'drogaria', 'medico', 'consulta', 'exame', //
      'dentista', //
    ],
    'subscriptions': [
      'assinatura', 'netflix', 'spotify', 'streaming', 'disney', //
      'prime video', //
    ],
    'leisure': [
      'cinema', 'show', 'bar ', 'cerveja', 'jogo', 'viagem', 'passeio', //
      'presente', 'roupa', 'tenis', 'shopping', //
    ],
    'home': ['limpeza', 'material', 'movel', 'moveis', 'utensilio'],
    'rent': ['aluguel'],
    'utilities': [
      'conta de luz', 'luz', 'agua', 'internet', 'energia', 'gas ', //
      'telefone', //
    ],
    'interest-and-fees': ['juros', 'tarifa', 'multa', 'anuidade'],
  };
}
