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
      title: 'Renda do mês',
      text:
          'Tudo que entra em dinheiro no mês: salários e outras entradas que '
          'você cadastra em Minhas contas. O vale alimentação não entra aqui.',
    ),
    (
      title: 'Gastos do mês',
      text:
          'O previsto para o mês inteiro, em dinheiro: contas fixas, '
          'assinaturas, parcelas, dízimo e o que a planilha reserva para o '
          'dia a dia, menos a parte do mercado que o vale alimentação paga. '
          'Por isso ele aparece cheio já no começo do mês.',
    ),
    (
      title: 'Sobra ou falta',
      text:
          'Renda do mês menos gastos do mês. Se os gastos passam da renda, o '
          'Painel mostra quanto falta para fechar.',
    ),
    (
      title: 'Já gasto (Lançamentos)',
      text:
          'O que você já lançou no mês, separado por moeda. É diferente de '
          '"Gastos do mês": aquele é o previsto, este é o que já saiu.',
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
