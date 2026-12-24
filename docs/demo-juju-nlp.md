# Juju da demonstração com NLP clássico

O APK de demonstração roda o servidor dentro do celular, sem rede e sem chave de IA. No lugar do modelo de linguagem entra o `DemoChatClient`, que lê a frase da pessoa e chama as mesmas ferramentas do servidor da nuvem. Este documento registra como essa leitura foi melhorada com técnicas clássicas de processamento de linguagem natural (NLP), sem modelo de IA e sem custo, e como a melhora foi medida.

Relatório com gráficos (curvas de treino e validação, F1 por pedido, matriz de confusão e exemplos): [Juju da demonstração: evolução da precisão](https://claude.ai/artifact/KuzWE8KrAm5MBprdKbupe6).

Tudo fica em `server/lib/src/demo/`. O app, o servidor da nuvem e as regras de negócio não mudaram. A resposta continua passando pela conferência de valores do servidor: nenhum valor em reais sai sem origem no resumo do mês, no resultado de uma ferramenta ou na própria pergunta.

## Como a frase é lida

A leitura tem duas partes: o pedido (gastar, receber, cancelar, corrigir, perguntar…) e os campos (valor, categoria, data, forma de pagamento e qual lançamento antigo a frase cita).

### Pedido

1. **Pré-processamento** (`nlp/tokenizer.dart`, `nlp/portuguese_stemmer.dart`, `nlp/feature_extractor.dart`). A frase vira minúsculas sem acento, é quebrada em palavras e perde as palavras vazias ("o", "de", "no"). A lista de palavras vazias é curta de propósito: "era", "quanto" e "não" decidem o pedido e ficam. Cada palavra vira o radical por uma versão curta do RSLP, o removedor de sufixos do português ("gastei", "gastou" e "gastos" viram "gast"). Entram também marcas que resumem a frase: `#valor` (cita dinheiro), `#pergunta` e `#data`. Números viram `#num`. Na rodada 3, cada radical também entra em pedaços de 3 letras, para palavras da mesma família se encontrarem mesmo quando o radical não as junta.
2. **TF-IDF com similaridade de cosseno** (`nlp/tf_idf_index.dart`). Cada frase vira um vetor de pesos: o termo raro ("amortiz") pesa mais que o comum ("gast"). A frase nova é comparada com cada pedido pelo cosseno do ângulo entre os vetores. Na rodada 3, a comparação passou a ser com o centroide (a média) de cada pedido, e não com cada frase de treino.
3. **Naive Bayes multinomial** (`nlp/naive_bayes_classifier.dart`), com suavização de Laplace: soma uma contagem pequena a todo termo de todo pedido, para um termo nunca visto num pedido não zerar a chance dele.
4. **Conjunto com limite de confiança** (`nlp/ensemble_intent_classifier.dart`). A nota de cada pedido é a média ponderada do TF-IDF, do Naive Bayes e das regras antigas (`nlp/rule_intent_classifier.dart`), que continuam como um voto porque algumas acertam quase sempre. Se nem a maior nota passa do limite, o pedido é "não sei": a Juju mostra exemplos de frase em vez de chutar e gravar errado.
5. **Pergunta de conceito** (`nlp/help_retriever.dart`). "Cartão conta como despesa?" responde com o trecho mais parecido, por TF-IDF, dos textos de "Como o Cajui conta". Os textos foram copiados do app sem os exemplos com valor, porque a conferência de valores barraria um "R$ 600,00" que não veio do mês da pessoa. Sem trecho parecido, a Juju diz quais assuntos conhece. Não há conselho aberto.

### Campos

- **Valor** (`nlp/amount_extractor.dart`): busca gulosa, que em cada ponto pega o maior pedaço que forma um valor. "Trinta e cinco reais e cinquenta" é R$ 35,50; "uns 50 pila" e "trinta conto" são reais; "dois mil e quinhentos" é 2.500. Parcela ("3x"), dia ("dia 5") e tempo ("3 dias") não são dinheiro, e "um" sozinho é artigo ("um tênis de 250" é 250).
- **Categoria** (`nlp/category_matcher.dart`, `nlp/category_hints.dart`): primeiro a palavra exata, da mais longa para a mais curta ("conta de luz" antes de "luz", "gasolina" antes de "gás"); depois o mesmo radical ("feirinha" é a feira) ou um erro de digitação pela distância de edição (Levenshtein com troca de letras vizinhas: "farmacai" está a 1 de "farmacia"); por fim, nome de loja parecido com uma pista por trigramas de letras ("drogasil" se parece com "drogaria").
- **Forma de pagamento** (`nlp/payment_reader.dart`): a primeira dita ("no pix, não no cartão" é Pix), o cartão pelo nome ganha do "cartão" genérico, e uma letra errada ainda conta ("debto").
- **Data** (`nlp/date_reader.dart`): "ontem", "antes de ontem", "há 3 dias", "sexta passada", "dia 5". Sempre para trás: ninguém lança gasto no futuro. "Segunda parcela" não é segunda-feira.
- **Lançamento citado** (`nlp/edit_phrase.dart`, `nlp/entry_matcher.dart`): em "o de 45 era 54", "o de 45" aponta o lançamento e "era 54" é a mudança. Os lançamentos do mês ganham pontos pelo que bate (categoria ou descrição, valor, data) e vence o de maior pontuação; no empate, o mais recente. Se a frase cita algo que nenhum lançamento tem, a Juju avisa em vez de mexer no último.

`nlp/demo_slots.dart` junta a leitura dos campos num lugar só, usado pelas respostas que gravam (`DemoWrites`), pelas que corrigem (`DemoEdits`) e pela avaliação.

## Divisão dos dados

O conjunto começou com 660 frases inventadas, em português do dia a dia, com gírias, erros de digitação e frases longas. Cada uma tem o pedido certo; as de validação e de teste também têm os campos esperados, conferidos contra uma casa inventada com seis lançamentos (`server/test/demo/corpus/eval_house.dart`).

| Parte | Frases | Onde fica | Para que serve |
|---|---|---|---|
| Treino | 445 (162 até a rodada 3, 376 na rodada 4) | `server/lib/src/demo/nlp/intent_examples.dart` e `nlp/examples/` | o classificador aprende com elas ao subir |
| Validação | 69 | `server/test/demo/corpus/validation_set.dart` | escolher pesos, limite e o que muda em cada rodada |
| Teste | 68 | `server/test/demo/corpus/test_set.dart` | medida final da rodada 3; depois disso, só referência |
| Teste novo | 147 | `server/test/demo/corpus/fresh_test_set*.dart` | medida final da rodada 4, rodada uma vez só |
| Cadastro, validação | 26 | `server/test/demo/corpus/registry_phrases.dart` | ajustar os quatro pedidos de cadastro (rodada 5) |
| Cadastro, teste | 30 | mesmo arquivo | medida final da rodada 5, rodada uma vez só |

As frases de validação e de teste dizem o mesmo que as de treino com outras palavras, para medir se o classificador generaliza em vez de decorar. O teste foi escrito junto com as outras partes, antes de qualquer ajuste, e nada foi mudado olhando para ele. O teste novo foi escrito na rodada 4, antes das frases novas de treino, com outras vozes: a pessoa idosa e formal ("Boa tarde, minha filha. Como é que eu uso esse aplicativo?"), o jovem com gíria, quem digita sem acento e abrevia, e a frase longa com contexto.

**Trava contra vazamento** (`server/test/demo/leak_check_test.dart`): nenhuma frase de treino da rodada 4 em diante pode ter cosseno acima de 0,8 entre os pedaços de 3 letras dela e os de qualquer frase de validação, teste ou teste novo. A falha mostra só a frase de treino, para quem ajusta não ler as frases avaliadas. Ao ligar essa trava apareceu um achado: seis frases antigas e curtas do treino ("paguei o aluguel", "bom dia") já tinham par quase igual na validação ou no teste. Elas ficaram no treino para o antes e o depois serem comparáveis, mas isso deixa a validação e o teste antigo um pouco otimistas.

## Como medir

```
cd server
dart test test/demo/demo_eval_test.dart -r expanded
DEMO_EVAL_SPLIT=test dart test test/demo/demo_eval_test.dart -r expanded
DEMO_EVAL_SPLIT=fresh dart test test/demo/demo_eval_test.dart -r expanded
DEMO_EVAL_SPLIT=registry dart test test/demo/registry_eval_test.dart -r expanded
DEMO_EVAL_CURVE=1 dart test test/demo/learning_curve_test.dart -r expanded
```

A avaliação imprime acurácia, precisão, revocação e F1 por pedido, a matriz de confusão e o acerto de cada campo. O número principal é o F1 macro: a média do F1 de cada pedido, para o pedido raro pesar o mesmo que o comum. A avaliação também trava a validação: o teste automático falha se o F1 macro cair abaixo de 88% (85% até a rodada 3) ou os campos abaixo de 90%.

## Rodadas

| Rodada | O que mudou | F1 macro treino | F1 macro validação | Distância | Campos validação |
|---|---|---|---|---|---|
| Linha de base | expressões regulares em cascata | 71,1% | 58,2% | 12,9 | 75,0% |
| 1 | TF-IDF por frase + Naive Bayes (alfa 1) + regras, pesos iguais, limite 0,35 | 96,1% | 70,6% | 25,5 | 75,0% |
| 2 | regras com metade do peso, limite 0,25; campos com busca gulosa, radical, Levenshtein e trigramas; lançamento citado | 99,4% | 88,4% | 11,0 | 100,0% |
| 3 | TF-IDF por centroide, pedaços de 3 letras, alfa 0,3 | 98,7% | 90,5% | 8,2 | 100,0% |
| 4 | treino de 162 para 376 frases, mesmo classificador | 97,3% | 91,5% | 5,8 | 100,0% |
| 5 | quatro pedidos novos, de cadastro, e 69 frases de treino | 96,1% | 94,2% | 1,9 | 100,0% |

Nas rodadas 1 a 3, as frases de treino não mudaram; na 4, só elas mudaram. Em todas, nenhuma frase de validação ou de teste, nem paráfrase próxima delas, entrou no treino, e nenhuma regra foi escrita para uma frase específica que falhou.

**Como ler a tabela.** Treino alto e validação baixa é sobreajuste (overfitting): o classificador decorou as frases que viu. Os dois baixos é pouco ajuste (underfitting): faltam sinal, termos ou exemplos. A regra de parada combinada era: se numa rodada a validação piorasse enquanto o treino melhorava, voltar para a rodada anterior.

**Rodada 1.** A validação subiu 12 pontos, mas a distância para o treino ficou em 25 pontos: sobreajuste. A matriz de confusão mostrou duas causas. O TF-IDF comparava com cada frase de treino, e a frase de treino sempre achava a si mesma (cosseno 1), o que inflava o treino. E o voto das regras pesava um terço da nota; como as regras dizem "não sei" para tudo o que não conhecem, 13 frases boas da validação foram parar em "não sei".

**Rodada 2.** Pesos e limite saíram de uma busca em grade olhando só a validação. Ficou um ponto do meio da faixa boa, e não o máximo da grade (89,7%): com 69 frases, 1 ponto é uma frase só, e escolher o máximo seria sobreajustar à própria validação. Os campos foram de 75% para 100% na validação. No caminho apareceram dois defeitos antigos: a pista "gas" pegava "gastei" ("gastei muita coisa" virava conta de luz) e a pista "99", do aplicativo de corrida, pegava valores ("gastei 99 no mercado"). A distância entre treino e validação caiu para 11 pontos, mas o TF-IDF ainda comparava com cada frase.

**Rodada 3.** Para decorar menos, o TF-IDF passou a comparar com o centroide de cada pedido, e os radicais ganharam os pedaços de 3 letras. Duas tentativas desta rodada foram descartadas:
- *Pares de palavras vizinhas (bigramas)* deixaram o treino maior (96,0% → 97,4%) e a validação menor (90,5% → 89,4%). É o sinal de sobreajuste da regra de parada, e a ideia saiu.
- *Centroide com alfa 1* teve a menor distância entre treino e validação (96,0% × 90,5%), mas errava frases do próprio treino, entre elas "o que gastei este mês?", que a própria Juju sugere. Aqui a distância pequena vinha de pouco ajuste, e não de generalizar melhor. Com alfa 0,3 o treino voltou a 98,7% e a validação ficou em 90,5%.

A validação subiu em todas as rodadas, então nenhuma foi revertida.

**O gap de 11 pontos da rodada 2 era decoreba?** Em parte. O TF-IDF por frase fazia cada frase de treino achar a si mesma, e isso inflava o treino; trocar pelo centroide tirou essa vantagem e o gap caiu para 8,2 pontos, com a validação subindo. O resto do gap se explica pela quantidade de exemplos, como mostra a curva abaixo.

### Curva por tamanho do treino

Mesmo classificador da rodada 3, treinado com uma parte das frases de treino de cada pedido:

| Parte do treino | Frases | F1 treino | F1 validação |
|---|---|---|---|
| 25% | 40 | 97,4% | 71,7% |
| 50% | 79 | 98,7% | 79,2% |
| 75% | 119 | 98,3% | 85,2% |
| 100% | 158 | 98,7% | 90,5% |

O treino fica parado perto de 98% e a validação sobe a cada parte a mais. A curva ainda não achatou: o que mais ajudaria agora são mais frases de treino, variadas e escritas sem olhar a validação, e não mais ajuste de pesos.

## Rodada 4: mais exemplos

A rodada 4 não mexeu no classificador: só o treino cresceu, de 162 para 376 frases (`server/lib/src/demo/nlp/examples/`).

**Como as frases foram escritas.** Sem abrir a validação nem o teste, em registros variados: formal ("pode dar como pago o aluguel"), gíria ("ganhei uma grana de 60 vendendo roupa", "era 70 conto, não 90"), abreviação e sem acento ("vc consegue fazer o que?", "nao entendi como te usar"), número por extenso ("recebi oitocentos reais de comissão") e ordem trocada ("farmácia 47,80"). Os pontos fracos do relatório ganharam mais frases, sempre como exemplo de treino, sem regra nova:
- palavra que puxava sozinha para um pedido passou a aparecer em vários: "dinheiro" em gasto, renda, lista e números; "não" em ajuda, gasto, cancelamento, troca de categoria e contas a pagar; "quantos" e "quantas" na lista e nas contas a pagar;
- correção, conceito e lista ganharam de 18 a 20 frases cada.

Das 225 frases escritas, 11 bateram acima de 0,8 na trava contra vazamento e saíram; ficaram 214.

**Fontes pesquisadas.** Usadas só como referência de quais pedidos um assistente de finanças recebe e de como as pessoas falam de dinheiro. Nenhuma frase foi copiada, então nenhuma atribuição de texto é devida; ficam aqui como crédito:
- [MASSIVE](https://huggingface.co/datasets/AmazonScience/massive) (Amazon, CC BY 4.0): frases de assistente de voz em mais de 50 línguas, com pedidos como lista, data e conversa. Tem português de Portugal, e não do Brasil, o que pesou para não adaptar frases dele.
- [BANKING77](https://huggingface.co/datasets/PolyAI/banking77) (PolyAI, CC BY 4.0): 77 pedidos de atendimento bancário, em inglês. Serviu para conferir que cancelar, corrigir e perguntar saldo são pedidos separados também lá.
- Gírias de dinheiro no Brasil: [iDinheiro](https://www.idinheiro.com.br/conhecimento/quais-os-nomes-do-dinheiro-conheca-como-o-dinheiro-e-chamado/) e o [glossário financeiro do Nubank](https://blog.nubank.com.br/glossario-financeiro-brasileiro/) ("grana", "conto", "pila", "bufunfa").

**Treino × validação.** O treino caiu de 98,8% para 97,3% e a validação subiu de 90,5% para 91,5%; a distância caiu de 8,3 para 5,8 pontos. É o movimento de quem decora menos: com mais frases, cada uma pesa menos e o centroide de cada pedido fica mais geral. A regra de parada não disparou.

**Os pesos foram reajustados?** Não. Uma busca em grade com o treino novo achou alfa 0,1 com 93,0% na validação, uma frase a mais que o 0,3 em vigor. Pelo mesmo motivo da rodada 2 (uma frase é 1,5 ponto), ficou 0,3. O piso da avaliação subiu de 85% para 88%.

**Curva com o treino novo** (`server/test/demo/learning_curve_test.dart`). Agora as frases de cada parte são sorteadas, com 5 sementes fixas, e o número é a média; na rodada 3 eram as primeiras frases de cada pedido.

| Parte do treino | Frases | F1 treino | F1 validação |
|---|---|---|---|
| 25% | 97 | 99,8% | 75,2% |
| 50% | 191 | 98,3% | 83,5% |
| 75% | 288 | 97,7% | 90,0% |
| 100% | 376 | 97,3% | 91,5% |

A curva achatou: do 75% ao 100% a validação sobe só 1,5 ponto. Mais frases do mesmo tipo rendem pouco agora; o próximo ganho tem de vir de sinal novo ou de frases de outras pessoas.

### Teste novo

Escrito e commitado antes das frases novas de treino, com 147 frases e 86 campos, e rodado uma vez, no fim:

| | Acurácia | F1 macro | Campos |
|---|---|---|---|
| Regras (linha de base) | 49,0% | 51,1% | 73,3% |
| Treino da rodada 3 (162 frases) | 83,0% | 82,4% | 93,0% |
| Treino da rodada 4 (376 frases) | 86,4% | 86,2% | 93,0% (80 de 86) |

O treino da rodada 3 também foi medido no teste novo, uma vez, só para separar o efeito das frases novas: 3,8 pontos de F1. Os pedidos mais fracos no teste novo são ajuda (63,2%), conceito (66,7%) e "não sei" (69,6%): frases de conversa curtas ("salve", "oi sumida kkk") se parecem entre si e com pergunta geral. Os campos ficaram em 93%, e não nos 100% da validação: o teste novo tem frases que a leitura de campos ainda não cobre bem.

No teste antigo, que já tinha sido visto e agora é só referência, o F1 foi de 85,0% para 87,6% (de 10 para 8 erros), campos 100%.

## Rodada 5: cadastrar pela conversa

A Juju passou a cadastrar, corrigir, apagar e trazer de volta cartão, parcela no cartão, dívida e conta fixa ("cadastra o cartão Arara, fecha dia 3 e vence dia 10"). O classificador ganhou quatro pedidos: cadastrar, corrigir cadastro, apagar cadastro e desfazer. Os campos do cadastro são lidos em `server/lib/src/demo/registry/`.

Nada é gravado de primeira. A frase vira uma proposta com o que foi entendido, e só o "sim" grava; assim, um pedido mal lido aparece na tela antes de mudar qualquer coisa.

| Parte | Frases | Acurácia |
|---|---|---|
| Cadastro, validação | 26 | 100,0% |
| Cadastro, teste (rodado uma vez) | 30 | 80,0% |

A distância de 20 pontos diz que a validação de cadastro é pequena e otimista: o número que vale é o do teste. Os pedidos antigos não pioraram com os novos: o F1 da validação foi de 91,5% para 94,2%. O teste novo da rodada 4 não foi rodado de novo, para continuar sendo uma medida única.

## Resultado no teste

Rodado uma vez, depois da rodada 3, com as 68 frases que nunca entraram em ajuste nenhum:

| | Acurácia | F1 macro | Campos |
|---|---|---|---|
| Regras (linha de base) | 63,2% | 62,3% | 75,0% |
| Classificador final | 85,3% | 85,0% | 100,0% (56 de 56) |

O teste ficou 5,5 pontos abaixo da validação (90,5%). É o esperado: a validação foi usada para escolher pesos e limite, então ela é um pouco otimista. O número que vale para dizer "quanto a Juju da demonstração acerta" é o do teste.

### Ajuste depois do teste

A CI do app pegou uma regressão que os testes do servidor não pegavam: "Para onde foi o dinheiro deste mês?", uma das sugestões que o próprio app mostra na conversa, passou a ser lida como pergunta de conceito (a palavra "dinheiro" só aparecia em conceito no treino). As quatro sugestões fixas do app (`AssistantSuggestions`) entraram no treino, que ficou com 162 frases. Não são frases de validação nem de teste: são entradas que a demonstração recebe com certeza, e um teste novo trava que elas sejam lidas certo.

Com elas, o treino ficou em 98,8% e a validação continuou em 90,5%. O teste não foi rodado de novo, para continuar sendo uma medida feita uma vez só; o 85,0% acima é o do classificador da rodada 3 sem essas quatro frases.

## Limites

- **Conjunto pequeno.** Com 147 frases no teste novo, uma frase ainda vale perto de 0,7 ponto de F1.
- **Frases de um autor só.** Treino, validação e os dois testes foram escritos pela mesma pessoa que escreveu o classificador; o teste novo muda a voz, mas não o autor. Gente de fora fala de outros jeitos, e o número real de uso deve ser menor (BL-133).
- **Os erros que sobraram no teste antigo** (10 de 68 na rodada 3, 8 na rodada 4): uma palavra que só aparece num pedido no treino puxa para ele ("dinheiro" levou um gasto para pergunta de conceito; "não" levou "socorro, não sei usar" para correção); "a padaria foi 10 reais" foi lida como gasto novo; "gastos recentes" e "o que são os gastos do mês?" se confundem entre lista e conceito. Duas coisas numa frase só também não são separadas.
- **Ajuda só recupera.** A pergunta de conceito responde com um trecho pronto. Pergunta que nenhum trecho cobre recebe a lista de assuntos.
- **Extrato em imagem.** A demonstração lê só o texto que o app já extrai da página; o servidor não faz reconhecimento de texto (OCR) e não ganhou um.
- **Não avaliado no aparelho** com as frases do conjunto: a avaliação roda no servidor, com a mesma casa inventada. O caminho de ponta a ponta (frase → ferramenta → registro → conferência de valores) é coberto pelos testes de `server/test/demo_juju_test.dart`.
