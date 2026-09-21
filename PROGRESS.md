# Progresso

Registro vivo do projeto. Atualizado ao fim de cada passo e **antes** de começar qualquer tarefa longa, para que o trabalho possa ser retomado de onde parou sem depender de memória.

## Fase atual

**Fase 6 — Implementação**, com a **Fase 5 — Segurança** correndo junto (ela é contínua). Não há mais checkpoint até o fim: cada passo é uma branch, com testes e PR próprio, e o relatório vem depois.

## Como retomar

1. `git status`, `git branch --show-current` e `git log --oneline -5`.
2. Ir às listas abaixo: o trabalho continua no **primeiro item desmarcado**. Item marcado tem commit; item desmarcado com arquivos no disco está pela metade — conferir o que existe antes de refazer.
3. Comandos úteis, da raiz: `export PATH="/c/dev/flutter/bin:$PATH"` · `flutter analyze` (cobre o workspace) · `dart run tool/code_metrics/bin/check.dart` · `flutter test` em `packages/design_system` e em `packages/design_system/gallery` · `dart test` em `tool/code_metrics` e em `packages/domain`.

## Pendências do dono

O que só o dono do produto pode fazer. Guias passo a passo: [Oracle Cloud](docs/ops/guia-oracle-cloud.md) · [DeepSeek](docs/ops/guia-deepseek.md).

| # | Pendência | Estado | Trava o quê |
|---|---|---|---|
| 1 | Criar a conta na Oracle Cloud e escolher a região de origem (São Paulo ou Vinhedo) | aberta | Fase 7 |
| 2 | Decidir se converte a conta para pagamento por uso, com orçamento de US$ 1 (recomendado: evita o recolhimento da VM) | aberta | Fase 7 |
| 3 | Criar a conta na DeepSeek, colocar o menor crédito e gerar a chave de API — guardada no gerenciador de senhas, nunca no repositório | aberta | F6-04 com a IA de verdade; Fase 8 |
| 4 | Conectar um celular Android com depuração USB | aberta | Spike C (F4-04) e F6-07 |
| 5 | Criar conta na Vercel e num DNS dinâmico gratuito | aberta | Fase 7 |

## Lista de verificação — Fase 6, com a Fase 5 embutida

Cada passo: uma branch, testes junto do código, PR com descrição. O que é de segurança entra no passo em que o risco nasce, e não num documento no fim.

- [x] **F4-close** Fase 4 mergeada (PR #5, `d51a0dd`); as 16 ADRs aceitas; RNF-PERF-06 ajustada pela ADR-007; preço da DeepSeek lido (BL-001); Android SDK instalado e `flutter doctor` limpo (BL-008); guias de Oracle e DeepSeek escritos
- [ ] **F4-04** Spike C · Android em aparelho real — **espera a pendência 4**. Pode ser feito a qualquer momento; não trava os passos 1 a 6
- [x] **F5-01** `docs/security/threat-model.md`: ativos, atores e 30 ameaças (numeradas de T-01 a T-38, por fronteira) em STRIDE sobre as três fronteiras de confiança, cada uma com o controle, a ADR e **o passo da Fase 6 em que o controle nasce**. Cada passo abre consultando a coluna "Nasce em"
- [x] **F5-02** `docs/security/asvs-checklist.md`, gerado por `tool/security/build_asvs_checklist.py` a partir do CSV oficial do ASVS 5.0.0: 253 requisitos de nível 1 e 2 — 13 atendidos, 150 planejados (com o passo em que nascem), 86 que não se aplicam e 4 exceções com controle compensatório (BL-013). A cada passo da Fase 6, trocar "planejado" por "atende" na tabela `SECTIONS` do script e gerar de novo (o CSV se baixa pelo comando que está no cabeçalho do script)
- [x] **F6-01** Domínio puro em `packages/domain` (branch `feat/domain-core`, PR #7). Um teste por regra, nomeado pela `RN-xxx`; cobertura acima de 80%. Cada subitem é um commit; as regras estão em `docs/spec/rules/<arquivo>.md`
  - [x] **a** Fundação: `Money` (RN-101 a 103), `Tender`, `TenderAmounts` (RN-110, 111), `CalendarDay`, `BudgetMonth`, `Result`/`Failure` selados, porta `Clock`. O verificador passou a contar uma hierarquia selada como um tipo só
  - [x] **b** Renda e vale (`income-and-tenders.md`): `VoucherAccount` (RN-120 a 123, com a falha `VoucherBalanceExceeded`), `IncomeSource`, `IncomeReceipt` e `MonthIncome` (RN-130 a 135). A elegibilidade ao vale (RN-112, 113) é atributo da categoria e entra no subitem c
  - [x] **c** Lançamento e pagamento (`entries-and-payments.md`): `Block`, `Category`, `PaymentMethodKind`, `PaymentLine`, `Entry.create` (RN-104, 112, 201 a 206), `Reversal.create` (RN-209 a 211), `PossibleDuplicate` (RN-221), `ExceptionalSpending` (RN-240, 241) e cinco falhas tipadas. Peças de teste reutilizáveis em `test/support/fixtures.dart`. O mês em que cada linha conta (RN-250 a 252) entra com o cartão, no subitem d. A data sem hora chama-se `LocalDate`, como no modelo de dados
  - [x] **d** Cartão (`credit-card.md`), em `lib/src/card/`: `CreditCard.create` (E-CARD-01), `StatementCycle` (RN-303, 304), `InstallmentPlan` + `Installment` (RN-311 a 314), `Entry.spentIn` (RN-250, 310, 312), `CardStatement` como visão calculada (RN-330 a 332), `StatementReserve` (RN-320, 341), `Settlement` (RN-340, 342, 344) e `CategoryNamePolicy` (RN-207, 301, E-CARD-02)
  - [x] **e** Blocos e plano do mês (`blocks-and-budget.md`), em `lib/src/budget/`: `AmountRange` (E-BUDG-01), `MonthSpan` (vigência), `FixedExpense` + `FixedOccurrence` (RN-410 a 415), `VariableBudget`, `PlannedVariable.allocate` (vale primeiro, na ordem do plano: RN-425, 426), `MonthPlan` (RN-430), `Reallocation` (RN-403, E-BUDG-04) e `MonthClose` (RN-440 a 442, E-BUDG-02). O cenário completo de setembro de 2026 está em `test/support/scenario.dart`
  - [x] **f** Dívidas (`debts.md`), em `lib/src/debts/`: `Debt.create` (E-DEBT-01), saldo nominal, já pago, previsão de quitação (RN-510, 531, 541), `PayoffQuote` com envelhecimento (RN-511, 512), `DebtSchedule` — o `D` do plano, somando dívidas e parcelas de compras no cartão sem contar duas vezes (RN-503, 504) — e `PayoffSimulation` nominal (RN-533)
  - [x] **g** Indicadores e limite semanal (`indicators.md`), em `lib/src/indicators/`: `MonthSpending` (rotina × fora do padrão, RN-643, 648), `MonthIndicators` (resultado planejado e projetado, comprometimento, custo por dia, ajuste necessário, folga e opções de ajuste: RN-620 a 663), `BudgetWeek` (RN-644), `WeeklyLimit` (RN-641 a 647), `Percent` (RN-604, 632) e `BudgetAdjustment` (E-BUDG-03). `test/indicators/september_scenario_test.dart` reproduz o exemplo completo da especificação, centavo a centavo. **114 testes, cobertura de linhas de 95,4%** (medida com `dart pub global run coverage:test_with_coverage`)
- [x] **F6-02** Persistência, em `packages/persistence` (branch `feat/persistence`): portas `EventStore` e `SnapshotStore`; `FileEventStore` (JSON Lines por ano, AES-256-GCM por registro, cadeia SHA-256 conferível sem a chave, fila de um escritor, `append` + `fsync`, idempotência por `id`, descarte da linha pela metade); `FileSnapshotStore` (temporário + `rename`); `DataKey` (chave só por arquivo/credencial); `DbTool` (`keygen`, `verify`, `cat`, `export`). 25 testes, inclusive adulteração (T-31) e queda no meio da escrita (T-32). Medido: 50 mil eventos abrem em 2,4 s, 5 mil em 0,27 s (BL-028). Achado: cortar o fim do registro não quebra a cadeia → ameaça T-39, âncora no app, no F6-03
- [x] **F6-03** Backend (branch `feat/backend`). `packages/api_contract`: `ErrorCode` com os 45 códigos **gerado do catálogo** por `tool/contract/build_error_codes.py` (um teste compara o enum com o Markdown), `ErrorClass`, `ApiError`, `JsonReader` estrito (recusa campo a mais) e os DTOs de lançamento. `server/`: `App` compõe o `Pipeline` (ref → registro de acesso → barreira de erro → limite de taxa → autenticação); `FailureMapper` exaustivo por família selada de `Failure` (o domínio ganhou as famílias `EntryFailure`, `VoucherFailure`, `CardFailure`, `BudgetFailure`, `DebtFailure`); autenticação por desafio com ECDSA P-256 (`SignatureVerifier`, `ChallengeBook`, `SessionBook` com token opaco guardado por hash, `EnrollmentCodes` só por linha de comando); escopo só-leitura da web imposto no servidor; rotas `/v1/categories`, `/v1/entries` e `/v1/head` (âncora da T-39). 17 testes no servidor, 8 no contrato. **As rotas das outras features nascem junto de cada uma** (F6-06 em diante): saldo do vale (E-VOUCHER-01), plano do mês, cartão, dívidas, pareamento da web
- [x] **F6-04** Classificação de comprovante (branch `feat/receipt-classification`). No domínio, em `lib/src/receipts/`: `ReceiptText.clean` (caractere invisível e enchimento), `PiiRedactor` (os 11 marcadores da especificação; nome ligado a CPF × CNPJ), `ReceiptFieldReader` (valor pelo rótulo TOTAL, data, pagamento, parcelas, tipo do documento), `ProposedField`/`EntryProposal` com zonas de confiança, `RuleBasedClassifier` e a porta `ReceiptClassifier`. No servidor, em `lib/src/ai/`: `ClassificationPrompt` (bloco de dados com marcador aleatório), `AiSuggestion.parse` (esquema fechado; categoria só da lista; valor e data só se existirem no texto), `TokenBudget` gravado como evento, `CircuitBreaker`, `AiReceiptClassifier` (regras primeiro; IA por cima; nunca lança) e `DeepSeekChatClient` (`deepseek-flash`, JSON, sem raciocínio estendido, sem seguir redirecionamento). Rota `POST /v1/receipts/classify`, que só aceita texto. **A suíte de comprovantes maliciosos (INJ-01 a 07) roda nos testes do servidor.** A chamada real à DeepSeek só dá para exercitar depois da pendência 3 do dono; até lá o servidor sobe só com as regras. Fica para o F6-07: a descrição sugerida pela IA (RN-775, hoje ignorada de propósito), o cache de respostas (RN-778) e os exemplos no pedido (RN-769)
- [ ] **F6-05** App: navegação, tema e design system ligados; regra de importação por camada no verificador
- [ ] **F6-06** Lançamento manual de despesa, com pagamento dividido e vale
- [ ] **F6-07** Recebimento de compartilhamento + OCR + classificação (módulo nativo em Kotlin)
- [ ] **F6-08** Painel e indicadores
- [ ] **F6-09** Resumos diário, semanal e mensal
- [ ] **F6-10** Assistente
- [ ] **F6-11** Biometria e chave no Keystore; pareamento da web
- [ ] **F6-12** Build web de consulta
- [ ] **F6-13** Polimento: animação, som, microinteração
- [ ] **F6-14** Auditoria Lighthouse sobre o app

## Feito

| Data | Entrega | Referência |
|---|---|---|
| 2026-09-19 | Plano mestre das Fases 0–9 aprovado | — |
| 2026-09-19 | Marca aprovada: nome, plataforma, voz, logo, paleta, tipografia, iconografia, movimento e som | PR #1, `ea205fa` |
| 2026-09-19 | Pesquisa: 10 fontes + 26 referências de UX financeira; 221 decisões rastreáveis | PR #2, `eba0775` |
| 2026-09-20 | Especificação aprovada: 345 regras, 65 casos de uso, 134 requisitos não-funcionais | PR #3, `cba661f` |
| 2026-09-20 | Design system aprovado: pacote `packages/design_system`, gallery com 62 estados de tela, catálogo de 45 erros, `docs/design/`, verificador de tamanho | PR #4, `42f65ab` |
| 2026-09-20 | Arquitetura aprovada: C4, 16 ADRs, spike da web (Lighthouse 100/100/81) e spike do servidor (arm64 em 6 s) | PR #5, `d51a0dd` |

Onde está cada coisa: design system em [docs/design/](docs/design/README.md) · arquitetura em [docs/architecture/](docs/architecture/README.md) · erros em [docs/spec/error-catalog.md](docs/spec/error-catalog.md).

## Roteiro

| Fase | Entrega | Checkpoint | Estado |
|---|---|---|---|
| 0 | Nome e identidade (`docs/brand/`) | sim | **concluída** |
| 1 | Pesquisa (`docs/research/`) | não | **concluída** |
| 2 | Especificação funcional (`docs/spec/`) | sim | **concluída** |
| 3 | Design system e sample navegável (gallery Flutter) | sim | **concluída** |
| 4 | Arquitetura (`docs/architecture/`): C4, ADRs e spikes | sim | **concluída** — falta só a medição do spike C |
| 5 | Segurança (`docs/security/`): STRIDE e ASVS nível 2 — contínua | não | em andamento |
| 6 | Implementação em 14 passos | não | em andamento |
| 7 | Deploy: Oracle Cloud (ARM), Vercel, APK assinado | não | a fazer — depende das pendências 1, 2 e 5 |
| 8 | Estimativa de custo da IA (`docs/ops/ai-cost-estimate.md`) | não | a fazer — depende da pendência 3 |
| 9 | README de portfólio | não | a fazer |

## Decisões registradas

| Data | Decisão |
|---|---|
| 2026-09-19 | Nome do app: **Cajui** (marca sem acento; "Cajuí" em texto corrido). |
| 2026-09-19 | Android é o app de uso; a web desktop é modo consulta. Captura, OCR e compartilhamento só no Android. |
| 2026-09-19 | Custo fixo alvo: R$ 0 por mês; único custo variável aceito são os tokens da DeepSeek. |
| 2026-09-19 | Repositório privado no GitHub; torna-se público na Fase 9, após varredura do histórico. |
| 2026-09-19 | Som desligado por padrão com controle visível; o onboarding oferece ligar, com prévia. |
| 2026-09-19 | Cartão híbrido: à vista conta na data da compra; parcelada, no mês de cada parcela. Pagar a fatura nunca é despesa. |
| 2026-09-19 | O vale alimentação acumula e nunca se soma ao dinheiro. |
| 2026-09-19 | Semana de calendário, com o limite recalculado a cada semana. |
| 2026-09-19 | Web com `noindex`; SEO do Lighthouse vira exceção documentada. |
| 2026-09-19 | Design system é fonte única em `packages/design_system`; a gallery é a referência viva e o app só consome o pacote. Trocar a cor de todos os botões de ação = editar um token. |
| 2026-09-19 | Barra de qualidade de UX: alto padrão — microcopy, tom de voz, paleta e iconografia tratados como entregáveis. |
| 2026-09-20 | Especificação aprovada com as 18 propostas de modelagem de `docs/spec/README.md`. |
| 2026-09-20 | Design system, telas de estado e sons aprovados como apresentados na gallery. |
| 2026-09-20 | Falta do mês: fica o **barro** (`ShortfallStyle.calm`), a versão em vigor na gallery aprovada. O vermelho continua a um token de distância, se a decisão mudar. |
| 2026-09-20 | A gallery será publicada como peça de portfólio: é tratada como produto, não como ferramenta interna (BL-027). |
| 2026-09-20 | Arquitetura aprovada: as 16 ADRs aceitas, inclusive a exceção de boas práticas do Lighthouse (ADR-013) e o ajuste da RNF-PERF-06 (ADR-007), decididas por delegação do dono. |
| 2026-09-20 | Spike C fica para quando houver aparelho conectado; a implementação segue sem esperar. |
| 2026-09-20 | O dono autorizou a instalação do Android SDK e o aceite das suas licenças. |
