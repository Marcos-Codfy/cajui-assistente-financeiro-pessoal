# Meu mês — o modelo da planilha (RN-1000 a RN-1099)

Em 11/10/2026 o dono simplificou o controle e mandou as regras do app junto com a planilha que ele usa, com quatro abas: Meu Mês, Minhas Contas, Minhas Dívidas e Mês a Mês. Estas regras **substituem** as de orçamento por faixas, ajustes e fechamento manual do mês (`blocks-and-budget.md`, RN-4xx e RN-6xx que falam de mínimo, máximo, folga e fechamento). O resto da especificação continua valendo: cartão, vale, captura, assistente.

Os números de exemplo abaixo são **inventados**. A planilha do dono tem dados reais e nunca entra no repositório.

## Conceitos

| ID | Regra | Exemplo | Origem |
|---|---|---|---|
| RN-1001 | Cartão de crédito não é despesa, é forma de pagamento. Todo lançamento guarda o que foi comprado e por onde foi pago. A fatura é visão derivada, nunca uma linha de despesa | "Fatura do Nubank: R$ 250" não pode ser lançado | regra 1 do dono · RN-207 |
| RN-1002 | Dívida é só o que atravessa mais de um mês: parcelamento, carnê, conta atrasada, rotativo. Tem saldo, parcela por mês, tipo (parcelado, atrasado ou rotativo) e ordem de quitação. Compra no cartão paga inteira na fatura seguinte é gasto do mês | Conta atrasada de R$ 3.800, sem parcela; carnê de R$ 120 por mês | regra 2 |
| RN-1003 | O que sai está em exatamente quatro grupos: conta fixa, assinatura, dia a dia e parcela de dívida. A parcela de dívida vem da dívida cadastrada e nunca é digitada | Aluguel é conta fixa; Uber é dia a dia | regra 3 |
| RN-1004 | "Minhas contas" é uma lista de linhas: o que é, quanto por mês, grupo (conta fixa, assinatura ou dia a dia), onde se paga e uma observação. O valor é a estimativa maior; zero vale e significa "conta só o que for gasto". Cada linha aponta para uma categoria | Energia de R$ 170 a R$ 200 entra por R$ 200 | aba Minhas Contas |
| RN-1005 | Em cada categoria, o mês conta o maior entre o previsto e o gasto de verdade, nas duas moedas | Mercado previsto R$ 600, gasto R$ 700: conta R$ 700. Transporte previsto R$ 400, gasto R$ 150: conta R$ 400 | "use o maior" |
| RN-1006 | O que entra: um salário por pessoa da casa (o recebido substitui o esperado), as entradas avulsas do mês e o vale. O vale do mês é o que foi creditado no mês; sem crédito registrado, o do plano | Salários de R$ 1.800 e R$ 1.500; vale de R$ 500 | regra 4 · RN-131 |
| RN-1007 | Lançamento numa categoria de dívida sem dívida ligada (juros, tarifa) é gasto do dia a dia; pagamento de parcela ligado a uma dívida não conta de novo | Tarifa de R$ 30 entra no dia a dia | regra 3 |

## As contas do mês

Todas são função pura do domínio (`MonthBudget`), as mesmas no celular, na web e no servidor.

| ID | Regra | Exemplo (casa inventada) |
|---|---|---|
| RN-1010 | `dinheiro = salários + extras` | 1.800 + 1.500 = 3.300 |
| RN-1011 | `total que sai = fixas + assinaturas + dia a dia + parcelas + dízimo` | 1.270 + 60 + 1.100 + 120 + 330 = 2.880 |
| RN-1012 | `coberto pelo vale = min(vale, gasto com comida)`. Comida são as categorias que o vale paga (RN-112) | min(500, 600) = 500 |
| RN-1013 | `sai do bolso = total que sai − coberto pelo vale` | 2.880 − 500 = 2.380 |
| RN-1014 | `resultado = dinheiro − sai do bolso`. Zero ou mais: o mês fecha. Negativo: falta `−resultado` para fechar | 3.300 − 2.380 = 920, fecha. Com R$ 2.000 de renda: faltam 250 |
| RN-1015 | **Revogada em 11/10/2026.** `pode gastar por semana = max(0, dinheiro − fixas − assinaturas − parcelas − dízimo + coberto) ÷ 4`, arredondado para baixo. A tela mostra à parte quanto disso é vale (RN-111) | (3.300 − 1.270 − 60 − 120 − 330 + 500) ÷ 4 = 505, sendo 125 de vale |
| RN-1016 | `já está gasto = sai do bolso ÷ dinheiro`, em percentual inteiro. Passa de 100% quando o mês não fecha. Sem renda, não há percentual | 2.380 ÷ 3.300 = 72% |
| RN-1017 | Dízimo é um percentual configurável da renda em dinheiro, guardado em centésimos de por cento. Pode ser zero | 10% de 3.300 = 330 |
| RN-1018 | **Revogada em 11/10/2026.** A semana começa na segunda-feira, ou no dia 1 se o mês começou no meio dela. O gasto da semana é o do dia a dia, nas duas moedas, porque o limite também conta o vale | Segunda 19/10 a terça 20/10: R$ 130 de 505, restam 375 |
| RN-1019 | Pagar no vale nunca é recusado por saldo. O vale é o do mês (RN-1006), e o que passa dele só deixa de ser coberto (RN-1012). Substitui a RN-122, que recusava pelo saldo da operadora — número que a planilha não tem e que a tela deixou de mostrar | Vale de R$ 500, mercado de R$ 620 no vale: lança; R$ 500 cobertos, R$ 120 saem do bolso |

## Cartões

| ID | Regra | Exemplo |
|---|---|---|
| RN-1020 | Cada cartão tem limite, fechamento e vencimento. `usado no mês` = soma dos lançamentos do mês pagos com o cartão, menos estornos; a compra parcelada conta inteira no mês da compra. `sobra = limite − usado`. Aviso a partir de 50% e de 80% do limite, comparando centavos | Limite R$ 1.000: R$ 499,99 sem aviso; R$ 500,00 aviso de metade; R$ 800,00 aviso alto |

## Dívidas

| ID | Regra | Exemplo |
|---|---|---|
| RN-1030 | O saldo cai pelo calendário: a parcela nunca é digitada. Na parcelada, conta o maior entre as parcelas que a pessoa disse ter pago no cadastro e as que já venceram. Na de saldo informado, o saldo cai uma parcela a cada vencimento depois do dia informado, e nunca fica negativo | Saldo de R$ 1.000, parcela de R$ 300, dia 5: R$ 700 em 05/10 e zero em fevereiro |
| RN-1031 | A ordem de quitação é uma lista de dívidas; as que ela não cita vêm depois, na ordem em que foram cadastradas. Vale a lista mais nova inteira | "Primeiro a conta atrasada, depois o carnê" |
| RN-1032 | "Quanto ainda devo" no fim de um mês soma o saldo das dívidas e as parcelas de cartão que vencem depois dele | — |
| RN-1034 | No acompanhamento de uma dívida, a parcela do mês corrente só conta como paga quando a pessoa marca. As dos meses passados contam pelo calendário | Em 23/12, com vencimento dia 10 e sem "Paguei", a 5ª de 12 ainda é a próxima |
| RN-1035 | A tela Dívidas separa o que se paga direto do que está **dentro dos cartões**. A parcela de cartão se paga pela fatura: ela entra uma vez no total do que falta, e não vira uma segunda conta a pagar. O Início e a Juju dizem o mesmo total | R$ 300 de empréstimo e R$ 90 em parcelas no cartão: faltam R$ 390, e só o empréstimo tem "Paguei" |

## Mês a mês e plano

| ID | Regra | Exemplo |
|---|---|---|
| RN-1040 | O "Mês a mês" é calculado, nunca fechado à mão: para cada mês, do primeiro com algum fato até o atual, entrou (dinheiro), saiu (do bolso), sobrou ou faltou, e quanto ainda se devia no fim. Cada mês usa o plano que valia nele. Um lançamento atrasado muda o mês dele sozinho | — |
| RN-1050 | O plano não é obrigatório: sem ele, o mês conta só o que aconteceu. Depois de 30 dias de uso sem nenhuma conta cadastrada, o app sugere as contas pelo gasto dos últimos 30 dias, arredondando cada uma para cima, de dez em dez reais | R$ 523,40 de mercado vira R$ 530 |
| RN-1051 | O plano antigo é lido como o novo: a renda vira o primeiro salário (mesmo identificador, para o salário recebido continuar substituindo o esperado); cada fixo vira conta fixa; cada variável vira dia a dia pelo máximo; as parcelas digitadas soltas continuam contando até a pessoa salvar um plano novo | — |

## O saldo real

Desde 23/12/2026 (ADR-034). Substitui as contas de "sobrou ou faltou" (RN-1005, RN-1010 e RN-1013 a RN-1017): o previsto deixou de ser somado ao que aconteceu.

| ID | Regra | Exemplo |
|---|---|---|
| RN-1130 | **Meu saldo** é o dinheiro que há na conta: o saldo informado, mais o que entrou, menos o que saiu. Todo gasto em dinheiro tira do saldo na hora. Compra no cartão não tira; pagar a fatura tira. O vale fica de fora (RN-111) | Saldo de R$ 3.000 e padaria de R$ 50: R$ 2.950, mesmo com a padaria dentro do previsto |
| RN-1131 | A pessoa informa quanto há no banco, e o número dela vale no lugar do que estava lançado até ali. Sem isso, o saldo é só o que entrou menos o que saiu no mês, e a tela diz que é parcial | Feira de R$ 50 lançada hoje, depois "tenho R$ 2.000": o saldo é R$ 2.000 |
| RN-1132 | Conta cadastrada e não paga **não mexe no saldo**. Ela aparece em "Falta pagar" | Saldo de R$ 3.000 e aluguel de R$ 1.000 em aberto: o saldo continua R$ 3.000 |
| RN-1133 | A conta só fica paga quando a pessoa diz: "Paguei" lança o gasto e tira a conta da lista. "Desfazer" devolve os dois | — |
| RN-1134 | "Falta pagar" junta contas fixas e assinaturas, parcelas de dívida, faturas e o dízimo do que entrou. Gasto do dia a dia não entra: é estimativa, e não conta | — |
| RN-1135 | Um gasto já lançado que parece ser o pagamento é oferecido ("É este?"). Confirmar marca a conta como paga sem descontar de novo; o app nunca decide sozinho | Aluguel lançado à mão no dia 5, conta em aberto: a tela pergunta |
| RN-1136 | O Painel, Meu dinheiro, o widget e a Juju dizem o mesmo número | — |
| RN-1137 | O salário que ainda não caiu aparece à parte, com esse nome, e nunca entra no saldo | "Ainda deve entrar R$ 1.500 de salário" |
| RN-1138 | O previsto só aparece ao lado do gasto, em palavras, e nunca somado a ele | "previsto R$ 700,00 · passou R$ 42,30" |

## Metas e combinados

| ID | Regra | Exemplo |
|---|---|---|
| RN-1140 | Uma meta tem nome, valor e, se a pessoa quiser, um mês. O guardado é a soma do que ela disse que guardou, menos o que tirou | — |
| RN-1141 | Com prazo, a meta diz quanto falta guardar por mês, arredondado para cima | Faltam R$ 1.000 em 3 meses: R$ 333,34 por mês |
| RN-1142 | Dinheiro guardado numa meta sai do saldo, porque deixou de estar disponível | — |
| RN-1150 | A Juju guarda combinados (com data para cobrar) e o que a pessoa pede para lembrar. A pessoa vê e apaga tudo. São no máximo 30 abertos, de até 80 letras | "Segurar o delivery até domingo" |
| RN-1151 | A **próxima atitude** é uma só, a mais urgente: conta vencida; saldo que não cobre as contas; saldo do banco por informar; combinado vencido; conta que vence logo; categoria que subiu; meta que cabe no saldo. Conta com um lançamento parecido vira pergunta, para ninguém pagar duas vezes (RN-1135). No Painel, a conta a pagar é mostrada pela própria conta, com o "Paguei", e não por um aviso. | Aluguel vencido e um gasto de aluguel sem ligação: "Aluguel já foi paga?" |
| RN-1152 | O **relatório** compara o período com outro do mesmo tamanho: os últimos 7 dias com os 7 anteriores, ou do dia 1 até hoje com os mesmos dias do mês passado. Dinheiro e vale ficam separados (RN-111) | De 1 a 10 de outubro se compara com 1 a 10 de setembro |
| RN-1153 | **"Posso comprar?"** responde com o saldo de agora, o que falta pagar e o que restaria depois da compra. Salário que não caiu não conta | — |
| RN-1154 | O **ritmo** é a média diária do dia a dia, sem as contas fixas, e só aparece quando já há dias suficientes no mês. É estimativa, e é dito assim | — |
| RN-1155 | Soma, diferença e média são feitas pelo servidor, a pedido da Juju. A IA não faz conta de cabeça, e a resposta só cita valor que veio de uma ferramenta, do contexto ou da pessoa (RN-943) | — |
| RN-1156 | A Juju só diz que gravou quando algo foi gravado naquela pergunta. Dizendo sem gravar, a resposta volta ao modelo uma vez; insistindo, a pessoa lê que nada mudou | "Registrei seu salário" sem registro vira "Não consegui gravar isso, e nada mudou no app" |
| RN-1157 | Na conversa por voz, quem confirma a gravação é o servidor, na hora, sem esperar a IA redigir. A IA só acrescenta o que falta, e repetir a confirmação não é falado | "Gastei 45 no mercado" → "Lancei R$ 45,00: Mercado." |

## Para onde foi e a conta do mês

| ID | Regra | Exemplo |
|---|---|---|
| RN-1160 | **Para onde foi** só conta o que já saiu do dinheiro. Compra no crédito aparece quando a fatura é paga, dividida pelos tipos de gasto das compras dela; o que passa das compras lançadas fica sem detalhe. O vale fica fora | Fatura de R$ 500 paga pela metade: metade de cada compra |
| RN-1161 | **A conta** lista o que entrou e o que saiu, chega ao saldo, e só depois mostra o que falta pagar | — |
| RN-1162 | O **mês a mês** compara cada mês com o anterior: quanto o saldo mudou e o grupo que mais subiu. O mês corrente não entra na sequência de meses positivos, e mês que fecha em zero não é positivo | — |

## Levar o mês para fora

| ID | Regra | Exemplo |
|---|---|---|
| RN-1090 | O mês sai em planilha (`.xlsx`), com duas abas. **Resumo** traz os números do Meu mês, com as palavras da planilha (RN-1010 a RN-1017, RN-1060). **Lançamentos** traz uma linha por lançamento do mês, com data, descrição, categoria, grupo, forma de pagamento e as colunas de **dinheiro** e de **vale**, nunca somadas (RN-111). A compra parcelada diz em quantas vezes. O estorno tem linha própria, negativa, no mês em que o dinheiro voltou, mesmo se a compra foi de outro mês. No celular o arquivo sai pela tela de compartilhar do Android; na web, como download | Outubro: mercado de R$ 86,00 em 03/10 (R$ 30,00 no vale e R$ 56,00 no Pix), ônibus de R$ 50,00 no Pix em 05/10 e o estorno de R$ 10,00 do ônibus em 07/10. Saem três linhas: o dinheiro soma R$ 96,00 (56 + 50 − 10) e o vale, R$ 30,00 |

## Linguagem

| ID | Regra |
|---|---|
| RN-1060 | A tela usa as palavras da planilha: "o que entra", "o que sai", "sobrou ou faltou", "já está gasto". Nada de "déficit", "comprometimento", "provisionamento" ou "pior caso". Tom descritivo, nunca de culpa |
