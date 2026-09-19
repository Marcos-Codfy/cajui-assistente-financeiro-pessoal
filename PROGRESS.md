# Progresso

Registro vivo do projeto. Atualizado ao fim de cada passo e **antes** de começar qualquer tarefa longa, para que o trabalho possa ser retomado de onde parou sem depender de memória.

## Fase atual

**Fase 2 — Especificação funcional** · a iniciar. A Fase 1 (pesquisa) está concluída.

## Próxima ação exata

Abrir a branch `docs/phase-2-spec` a partir de `main` e começar por `docs/spec/problem.md` (o problema real, a lógica da planilha e o conceito "cartão é forma de pagamento"). Em seguida, nesta ordem: `glossary.md` · `business-rules.md` (RN-001…) · `data-model.md` · `use-cases.md` · `sharing-flow.md` · `feedback.md` · `assistant.md` · `personas-and-journeys.md` · `non-functional.md` · `README.md`.

Antes de escrever as regras de negócio, levar ao dono do produto as decisões pendentes da Fase 2 listadas abaixo. A Fase 2 termina em **checkpoint**: parar e esperar aprovação.

## Feito

| Data | Entrega | Referência |
|---|---|---|
| 2026-09-19 | Plano mestre das Fases 0–9 aprovado | — |
| 2026-09-19 | Nome escolhido: **Cajui** | `docs/brand/naming.md` |
| 2026-09-19 | Repositório privado criado; `.gitignore`, `.gitattributes`, `.editorconfig` | `main` |
| 2026-09-19 | Pesquisa: 10 fontes normativas lidas + 26 referências de UX financeira com DOI conferido; 221 decisões rastreáveis; 21 pontos em que a pesquisa muda o plano | `docs/research/`, PR #2 |
| 2026-09-19 | Marca aprovada: plataforma, voz e microcopy, logo (8 variantes geradas por script), paleta com contraste medido, tipografia, iconografia com estudo 3D, movimento e som, prancha visual | PR #1, `ea205fa` |

## Em andamento

| Branch | O que é | Onde parei |
|---|---|---|
| — | Nenhuma branch aberta | — |

## Roteiro

| Fase | Entrega | Checkpoint | Estado |
|---|---|---|---|
| 0 | Nome e identidade (`docs/brand/`) | sim | **concluída** |
| 1 | Pesquisa (`docs/research/`): 10 fontes + literatura de UX financeira | não | **concluída** |
| 2 | Especificação funcional (`docs/spec/`) | sim | próxima |
| 3 | Design system e sample navegável (gallery Flutter) | sim | a fazer |
| 4 | Arquitetura (`docs/architecture/`): C4, ADRs e 3 spikes medidos | sim | a fazer |
| 5 | Segurança (`docs/security/`): STRIDE e ASVS nível 2 — contínua | não | a fazer |
| 6 | Implementação em 14 passos | não | a fazer |
| 7 | Deploy: Oracle Cloud (ARM), Vercel, APK assinado | não | a fazer |
| 8 | Estimativa de custo da IA (`docs/ops/ai-cost-estimate.md`) | não | a fazer |
| 9 | README de portfólio | não | a fazer |

## Bloqueios

Nenhum no momento.

Pré-requisitos ainda não atendidos (só bloqueiam a Fase 6):

- Android SDK não instalado (`ANDROID_HOME` indefinido).
- Aparelho Android físico com depuração USB, para validar compartilhamento, biometria e OCR.
- Contas: Oracle Cloud, DeepSeek, Vercel.

## Decisões registradas

| Data | Decisão |
|---|---|
| 2026-09-19 | Nome do app: **Cajui** (marca sem acento; "Cajuí" em texto corrido). |
| 2026-09-19 | Android é o app de uso; a web desktop é modo consulta (painel, relatórios, chat). Captura, OCR e compartilhamento só no Android. |
| 2026-09-19 | Custo fixo alvo: R$ 0 por mês. Sem compra de domínio; único custo variável aceito são os tokens da DeepSeek. |
| 2026-09-19 | Repositório privado no GitHub durante o desenvolvimento; torna-se público na Fase 9, após varredura do histórico em busca de segredos. |
| 2026-09-19 | Som desligado por padrão com controle visível; o onboarding oferece ligar, com prévia. |
| 2026-09-19 | Marca aprovada: símbolo (fruto + castanha em C), assinatura "Todo mês rebrota.", paleta do Cerrado, par Fraunces + Geist. |
| 2026-09-19 | Design system é fonte única: componentes e tokens vivem em `packages/design_system`, a gallery é a referência viva e o app só consome o pacote. Mudar a cor de todos os botões de ação = editar um token. Um lint próprio proíbe cor e widget Material cru em `app/`. |
| 2026-09-19 | Barra de qualidade de UX: alto padrão — microcopy, tom de voz, paleta e iconografia (com 3D onde couber) tratados como entregáveis, não acabamento. |

## Decisões pendentes

| Fase | Pergunta |
|---|---|
| 2 | Compra parcelada no cartão entra no orçamento pela data da compra ou pelo mês da fatura? A literatura sustenta a data da compra (D-UX-05). |
| 2 | Sobra de vale alimentação acumula para o mês seguinte ou zera? |
| 2 | A semana do limite semanal é a de calendário ou uma fatia do mês? |
| 2 | Meta de SEO do Lighthouse: shell indexável sem dado nenhum, ou `noindex` com a meta registrada como exceção? (BL-020) |
| 2 | Redação da meta de segurança: "autoavaliado contra o ASVS 5.0.0 L2, com exceções listadas" (BL-013). |
| 3 | Déficit em vermelho (padrão de mercado) ou "barro" neutro com ênfase na ação? As duas versões lado a lado. |
| 4 | Meta de Lighthouse ≥ 90 no Flutter Web: confirmar com medição no spike, com a semântica ligada, antes de assumir. |
| 4 | Autenticação do modo consulta na web: QR a partir do Android, passkey ou camada da Vercel (BL-011). |
