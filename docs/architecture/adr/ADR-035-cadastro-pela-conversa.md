# ADR-035 — Cadastro pela conversa e resposta no celular

- **Estado:** aceita em 2026-12-23
- **Data:** 2026-12-23
- **Muda em parte:** a [ADR-021](ADR-021-assistente-que-age.md), no item 6 (toda pergunta ia ao servidor)

## Contexto

A Juju lançava e pagava, mas não mexia nos cadastros. Cartão, parcela, dívida e conta fixa só mudavam na tela. Além disso, perguntas simples como "qual meu saldo?" faziam a ida ao servidor e à IA para repetir um número que o celular já tinha.

Um lançamento errado se desfaz com um toque e muda um número. Um cadastro errado muda vários meses de uma vez: a fatura, as parcelas e a previsão das dívidas.

## Decisão

- **Lançar e pagar continuam diretos**, com Desfazer.
- **Cadastrar, corrigir e apagar passam por uma proposta.** A IA monta o pedido, o servidor confere com as regras do domínio e devolve um cartão com o que entendeu. Só o "sim" da pessoa grava. O "sim" é ligado à proposta por um identificador e a proposta vence.
- **Apagar não destrói.** O cadastro sai das listas por um fato novo no registro (`item.retired`), que pode ser desfeito. O que já foi lançado continua na história.
- **O celular responde saldo e falta pagar sozinho**, sem IA e sem rede, quando a frase é só essa pergunta. Qualquer coisa além disso segue para o servidor.
- **A conversa sobrevive ao reinício do servidor.** Ela fica num arquivo cifrado na pasta de dados e vence em 24 horas.

## Alternativas consideradas

- **Gravar o cadastro direto, com Desfazer.** Rejeitada: a pessoa pode só notar o erro na fatura seguinte.
- **Responder mais perguntas no celular.** Adiada: reconhecer a frase errada é pior do que esperar um segundo.

## Consequências

- **Bom:** o mesmo cadastro pode ser feito na tela ou na conversa, com as mesmas regras.
- **Bom:** a pergunta mais comum funciona sem internet.
- **Custo:** o cadastro pela conversa pede um toque ou um "sim" a mais.
- **Custo:** o servidor antigo recusa os fatos e os campos novos. O servidor é atualizado antes do app.
