import 'package:server/src/demo/nlp/feature_extractor.dart';
import 'package:server/src/demo/nlp/tf_idf_index.dart';

/// Um assunto da ajuda "Como o Cajui conta".
typedef HelpTopic = ({String title, String text});

/// Responde pergunta de conceito com o trecho mais parecido da ajuda "Como o
/// Cajui conta", por TF-IDF.
///
/// É recuperação, não conversa: a Juju da demonstração só repete o que o app
/// já explica, e quando nada se parece o bastante ela diz quais assuntos
/// conhece. Não dá conselho. Os textos são uma cópia dos do app sem os
/// exemplos com valores, porque a conferência do servidor barra valor em
/// reais que não veio do mês da pessoa.
final class HelpRetriever {
  new _(this._index, this._features);

  /// Monta o índice sobre [topics].
  factory of({
    List<HelpTopic> topics = defaultTopics,
    FeatureExtractor features = const FeatureExtractor(),
  }) => HelpRetriever._(
    TfIdfIndex.fit([
      for (final topic in topics)
        (topic, features.of('${topic.title} ${topic.title} ${topic.text}')),
    ]),
    features,
  );

  final TfIdfIndex<HelpTopic> _index;
  final FeatureExtractor _features;

  /// Abaixo disto, nenhum assunto responde a pergunta.
  static const _minimum = 0.15;

  /// O assunto que melhor responde [question], ou `null`.
  HelpTopic? answer(String question) {
    final scores = _index.scores(_features.of(question));
    if (scores.isEmpty) return null;
    final best = scores.entries.reduce((a, b) => b.value > a.value ? b : a);
    return best.value < _minimum ? null : best.key;
  }

  /// Os assuntos da ajuda do app, na ordem em que aparecem no Painel.
  static const defaultTopics = <HelpTopic>[
    (
      title: 'Meu saldo',
      text:
          'O dinheiro que há na conta: o saldo que você informou do banco, '
          'mais o que entrou, menos o que você já pagou. Conta cadastrada não '
          'sai do saldo; ela só sai quando você diz que pagou.',
    ),
    (
      title: 'Falta pagar',
      text:
          'As contas fixas, assinaturas, parcelas, faturas e o dízimo do mês '
          'que você ainda não marcou como pagos. Toque em "Paguei" quando '
          'pagar: o valor sai do saldo e a conta sai da lista.',
    ),
    (
      title: 'Depois de pagar tudo',
      text:
          'Meu saldo menos o que falta pagar. Se o saldo não cobre as contas, '
          'o Painel mostra quanto falta. O salário que ainda não caiu aparece '
          'à parte, sem entrar na conta.',
    ),
    (
      title: 'Gasto e previsto',
      text:
          'Em Meu mês, cada categoria mostra o que você já gastou e, ao lado, '
          'o previsto em Minhas contas. O previsto é só uma referência: ele '
          'nunca é descontado do saldo.',
    ),
    (
      title: 'Vale alimentação',
      text:
          'É outra moeda. Ele paga mercado e alimentação, tem saldo próprio e '
          'nunca se soma ao dinheiro. Compra dividida entre vale e Pix conta '
          'cada parte na sua moeda.',
    ),
    (
      title: 'Cartão de crédito',
      text:
          'Cartão é forma de pagamento, não despesa. A compra conta no gasto '
          'pelo que foi comprado (mercado, farmácia), e a fatura é só a soma '
          'do que foi comprado no cartão, para você saber quanto vai pagar.',
    ),
    (
      title: 'Sincronização',
      text:
          'O que você lança fica guardado no celular na hora e sobe para o '
          'servidor quando há conexão. O aviso no alto do Início diz quando '
          'foi a última vez; tocar nele sincroniza agora.',
    ),
  ];
}
