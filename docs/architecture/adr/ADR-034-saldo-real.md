# ADR-034 — O saldo real no centro

- **Estado:** aceita em 2026-12-23
- **Data:** 2026-12-23
- **Substitui:** o cálculo de "sobrou ou faltou" da [ADR-023](ADR-023-modelo-da-planilha.md)

## Contexto

O Painel mostrava a sobra do mês: a renda menos o maior valor entre o previsto e o gasto de cada categoria. O número misturava o que já tinha acontecido com o que ainda era previsão. Na prática:

- um gasto dentro do previsto não mudava nada na tela, e parecia que o app não tinha atualizado;
- uma conta cadastrada já descontava antes de ser paga, enquanto o dinheiro ainda estava no banco;
- conferir com o aplicativo do banco era impossível, porque o número não existia lá.

## Decisão

- O número principal é o **saldo real**. Ele parte do valor que a pessoa informa do banco e só muda quando dinheiro entra ou sai.
- A conta cadastrada fica em **falta pagar** até a pessoa dizer que pagou. O app sugere o lançamento parecido, mas quem confirma é ela.
- Pagar a fatura do cartão tira do saldo. A compra no cartão, não.
- **Depois de pagar tudo** é o saldo menos o que falta pagar, com a conta à vista.
- O previsto por categoria continua existindo como comparação em Meu mês, e nunca é somado ao gasto.

O saldo informado, o vínculo entre conta e pagamento, as metas e os combinados são fatos novos no registro. Eles viajam pelo mesmo caminho dos outros fatos do aparelho, e a versão mais nova de cada um vence. O cálculo fica no domínio, usado pelo app e pelo servidor.

## Alternativas consideradas

- **Descontar as contas em aberto do número principal.** Foi a primeira proposta. Rejeitada: escondia o dinheiro que ainda está na conta.
- **Marcar a conta como paga sozinha quando aparece um gasto parecido.** Rejeitada: dois gastos na mesma categoria trocavam de lugar, e a pessoa não sabia por que a conta sumiu.

## Consequências

- **Bom:** o número do app pode ser conferido com o do banco.
- **Bom:** Painel, widget, lembretes, planilha e assistente usam a mesma conta.
- **Custo:** a pessoa precisa informar o saldo uma vez e dizer o que pagou.
- **Custo:** um servidor antigo recusa os fatos novos. O servidor é atualizado antes do app.
