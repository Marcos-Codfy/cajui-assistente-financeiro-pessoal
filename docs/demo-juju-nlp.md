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

| 2 | regras com metade do peso, limite 0,25; marcas `#valor` e `#data` com a leitura nova; campos com busca gulosa, Levenshtein, radical e trigramas | 99,4% | 88,4% | 100,0% |

**Rodada 2.** Os pesos e o limite foram escolhidos por uma busca em grade (combinações de peso das regras, alfa, limite, peso do TF-IDF e centroides), olhando só a validação. Em vez do melhor ponto da grade (89,7%), ficou um ponto do meio da faixa boa (alfa 1, que é o Laplace padrão, regras com peso 0,5, limite 0,25), porque com 69 frases de validação a diferença de 1 ponto é uma frase só e escolher o máximo seria sobreajustar à validação. A validação subiu 18 pontos. A distância para o treino caiu de 25 para 11 pontos, mas continua: o TF-IDF ainda compara com cada frase.

Os campos foram de 75% para 100% na validação:
- valor por extenso e com gíria, por busca gulosa ("trinta e cinco reais e cinquenta", "uns 50 pila", "dois mil e quinhentos");
- categoria pela palavra mais longa primeiro ("conta de luz" antes de "luz"), pelo radical ("feirinha" é a feira), pela distância de edição ("farmacai") e por trigramas para nome de loja ("drogasil" se parece com "drogaria");
- forma de pagamento pela primeira dita, com tolerância a uma letra errada;
- data com dia da semana ("sexta passada"), "há 3 dias" e "antes de ontem";
- o lançamento antigo citado ("cancela o mercado", "o de 45 era 54") escolhido pela maior pontuação entre os do mês, e não mais só o último.

Dois defeitos antigos apareceram no caminho: a pista "gas" pegava "gastei" (a frase "gastei muita coisa" virava conta de luz), e a pista "99" (o aplicativo de corrida) pegava valores como "gastei 99 no mercado". Agora "gas" pede a palavra inteira e "99" saiu.

A linha de base das regras na validação foi de 58,2% para 58,8% nesta rodada, porque as regras também usam o cadastro para reconhecer categoria, e o cadastro ficou melhor. A tabela mantém o número medido na linha de base.

Ressalva honesta: os campos chegaram a 100% na validação em parte porque os erros dela guiaram as correções (o radical entrou por causa de "feirinha"). É para isso que a validação existe, mas por isso mesmo só o teste diz quanto disso generaliza.
