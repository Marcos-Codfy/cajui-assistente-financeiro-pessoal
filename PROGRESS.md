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
- [ ] **F5-01** `docs/security/threat-model.md`: STRIDE sobre as três fronteiras de confiança do `c4.md`
- [ ] **F5-02** `docs/security/asvs-checklist.md`: ASVS 5.0 nível 2, com as exceções do BL-013 justificadas
- [ ] **F6-01** Domínio puro em `packages/domain`: `Money`, `Tender`, `Entry` + `PaymentLine`, blocos, faixas, cartão e fatura derivada, dívidas, indicadores do mês, limite semanal. Um teste por regra, nomeado pela `RN-xxx`. Cobertura acima de 80%
- [ ] **F6-02** Persistência: registro de eventos em JSON Lines cifrado por registro, resumos, `dbtool`. Testes de queda no meio da escrita, de cadeia quebrada e de carga
- [ ] **F6-03** Backend: `packages/api_contract`, rotas `/v1`, autenticação por desafio, limite de taxa, erro no formato do catálogo
- [ ] **F6-04** Integração com a DeepSeek + classificador por regras + mascaramento + suíte de comprovantes maliciosos (F5)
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
