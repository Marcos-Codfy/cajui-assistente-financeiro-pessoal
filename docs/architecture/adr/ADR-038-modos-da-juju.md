# ADR-038 — Modos da Juju: rápida, mais capaz ou escolhida a cada pergunta

**Estado:** aceita · 28/12/2026
**Relacionadas:** [ADR-010](ADR-010-integracao-com-a-deepseek.md) · [ADR-037](ADR-037-a-juju-opera-o-app.md)

## Contexto

A conversa escrita usava sempre o modelo mais capaz, e a conversa por voz, sempre o rápido. Lançar um gasto por escrito esperava à toa, e pedir uma análise por voz trazia uma resposta mais simples. A pessoa não tinha como mudar isso.

## Decisão

Quatro modos, escolhidos em Ajustes ou pela conversa:

| Modo | Conversa escrita | Conversa por voz |
|---|---|---|
| Padrão | mais capaz (Pro) | rápido (Flash) |
| Juju Flash | Flash | Flash |
| Juju Pro | Pro | Pro |
| Inteligente | escolhido a cada pergunta | escolhido a cada pergunta |

- **O modo mora no aparelho** e vai no cabeçalho `x-cajui-modo` de cada pergunta. Sem o cabeçalho, que é o caso de um app antigo, vale o Padrão, e a Juju não oferece a troca.
- **No Inteligente, regras escolhem o começo.** Pedido de conselho, comparação, causa, plano, relatório ou "posso comprar?" começa no Pro. O resto começa no Flash. Nenhuma chamada à IA é gasta só para escolher.
- **O Flash passa a pergunta ao Pro** quando a própria Juju pede (ferramenta `pensar_melhor`), quando consulta o relatório ou o "posso comprar?", quando duas ferramentas são recusadas e quando a resposta traz um valor sem origem com nada gravado. O pedido de troca é descartado, e o Pro recebe a conversa como ela estava.
- **Se o Pro não atende** por lotação ou demora do provedor, o Flash responde. Nos modos fixos isso não acontece: vale a escolha da pessoa.
- **A resposta diz quem respondeu** no Inteligente, numa linha discreta.

## Alternativas

| Alternativa | Por que não |
|---|---|
| Uma chamada à IA só para classificar a pergunta | Mais uma espera em toda pergunta, justamente no modo que deveria ser mais ágil |
| Começar sempre no Flash e deixar só ele decidir | O modelo mais simples nem sempre percebe que a pergunta pede análise |
| Pedir a mesma resposta aos dois e ficar com a melhor | Dobra o custo e espera o mais lento |

## Consequências

- O servidor precisa ser atualizado antes do app.
- A pergunta que muda de modelo no meio paga as duas chamadas e demora mais que a que já começa no Pro.
- O Pro custa entre três e sete vezes o Flash por token, conforme o tipo (página oficial, 28/12/2026).
- Na demonstração não há IA generativa: a tela existe, mas o modo não muda as respostas.
