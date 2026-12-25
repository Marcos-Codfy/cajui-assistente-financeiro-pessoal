# ADR-037 — A Juju opera o app pela conversa

**Estado:** proposta · 25/12/2026
**Relacionadas:** [ADR-021](ADR-021-assistente-que-age.md) · [ADR-035](ADR-035-cadastro-pela-conversa.md)

## Contexto

A conversa já lançava gastos e guardava cadastros, mas respondia só com texto. Um dado que faltava virava mais uma pergunta, dois cadastros na mesma frase viravam duas conversas, e relatório, ajustes e telas ficavam fora dela.

## Decisão

A resposta do servidor passa a levar, além do texto, o que o app deve desenhar ou fazer.

- **O servidor diz o quê; o app calcula e desenha.** A resposta traz só o tipo e os parâmetros ("contas", "relatório de novembro", "tema escuro", "abrir metas"). Os números desenhados saem do domínio, no aparelho. No relatório, a IA escreve só o parágrafo de leitura, a partir de valores que o servidor calculou com o mesmo domínio.
- **Cadastro em ficha.** A ficha incompleta volta com a lista do que falta. Escolher um dia na tela não chama a IA: o servidor refaz a mesma ficha, com o mesmo identificador.
- **Vários numa frase** viram um conjunto, confirmado inteiro ou item a item.
- **Compatibilidade:** o app avisa, num cabeçalho, que sabe desenhar. Sem o aviso, o servidor responde como antes, e um app antigo continua funcionando.
- **O que não muda pela conversa:** chave de acesso, permissões do Android e apagar tudo. A Juju só leva até a tela.
- **Avisos com iniciativa** saem do domínio, sem IA.

## Alternativas

| Alternativa | Por que não |
|---|---|
| A IA devolver a tela pronta (HTML ou uma descrição de layout) | Números e botões ficariam por conta do modelo; não há como testar cada tela |
| Interpretar o texto da resposta no app | Depende da redação, que muda a cada resposta |
| Uma pergunta por dado que falta | Cada pergunta é uma chamada paga e mais uma espera |

## Consequências

- O servidor precisa ser atualizado antes do app.
- Cada pergunta leva a descrição de mais ferramentas; o provedor reaproveita essa parte entre chamadas.
- Um tipo novo de cartão exige versão nova do app. O tipo desconhecido é ignorado, e o texto continua valendo.
