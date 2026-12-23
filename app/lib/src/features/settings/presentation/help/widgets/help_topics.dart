/// Os assuntos da tela "Como o Cajui conta": um título e a explicação.
///
/// É texto, e não conta: os exemplos usam números redondos e inventados, e
/// quem faz as contas de verdade continua sendo o domínio.
typedef HelpTopic = ({String title, String text});

/// Os assuntos, na ordem em que a pessoa encontra os números no Painel.
const List<HelpTopic> helpTopics = [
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
