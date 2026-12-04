# Juju da demonstração com NLP clássico

O APK de demonstração roda o servidor dentro do celular, sem rede e sem chave de IA. No lugar do modelo de linguagem entra o `DemoChatClient`, que lê a frase da pessoa e chama as mesmas ferramentas do servidor da nuvem. Este documento registra como essa leitura foi melhorada com técnicas clássicas de processamento de linguagem natural (sem modelo de IA, sem custo) e como a melhora foi medida.

Tudo fica em `server/lib/src/demo/`. O app, o servidor da nuvem e as regras de negócio não mudam: a resposta continua passando pela conferência de valores do servidor (nenhum valor sai sem origem no resumo do mês, no resultado de uma ferramenta ou na própria pergunta).

## Divisão dos dados

O conjunto tem frases inventadas, em português coloquial, com gírias e erros de digitação, rotuladas com o pedido (gasto, entrada, cancelar, corrigir etc.) e, na validação e no teste, com os campos esperados (valor, categoria, data, forma de pagamento e qual lançamento antigo a frase cita).

| Parte | Frases | Onde fica | Para que serve |
|---|---|---|---|
| Treino | 158 | `server/lib/src/demo/nlp/intent_examples.dart` | o classificador aprende com elas ao subir |
| Validação | 69 | `server/test/demo/corpus/validation_set.dart` | ajustar limiar, pesos e palavras vazias |
| Teste | 69 | `server/test/demo/corpus/test_set.dart` | medida final, rodada uma vez só |

As frases de validação e de teste dizem o mesmo que as de treino com outras palavras, para medir se o classificador generaliza em vez de decorar. O teste foi escrito junto com as outras partes, antes de qualquer ajuste.

## Como medir

```
cd server
dart test test/demo/demo_eval_test.dart -r expanded
DEMO_EVAL_SPLIT=test dart test test/demo/demo_eval_test.dart -r expanded   # só no fim
```

A avaliação imprime acurácia, precisão, revocação e F1 por pedido, F1 macro (a média do F1 de cada pedido, para o pedido raro pesar o mesmo que o comum), a matriz de confusão e o acerto de cada campo.

## Rodadas

| Rodada | O que mudou | F1 macro treino | F1 macro validação | Campos validação |
|---|---|---|---|---|
| Linha de base | expressões regulares em cascata | 71,1% | 58,2% | 75,0% |
| 1 | TF-IDF (vizinho mais próximo) + Naive Bayes (alfa 1) + regras, pesos iguais, limite 0,35 | 96,1% | 70,6% | 75,0% |

**Rodada 1.** O classificador novo subiu a validação em 12 pontos, mas a distância entre treino (96%) e validação (71%) é grande: sinal de sobreajuste (overfitting). Duas causas na matriz de confusão: o TF-IDF compara com cada frase de treino, então a frase de treino sempre acha a si mesma (cosseno 1), o que infla o treino; e o voto das regras pesa um terço da nota, e as regras respondem "não sei" para tudo o que não conhecem, o que puxou 13 frases boas da validação para `unknown` (precisão de `unknown` em 26%).
