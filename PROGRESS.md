# Progresso

Registro vivo do projeto. Atualizado ao fim de cada passo e **antes** de começar qualquer tarefa longa, para que o trabalho possa ser retomado de onde parou sem depender de memória.

## Fase atual

**Fase 0 — Nome e identidade** · aguardando aprovação da identidade (checkpoint).

## Próxima ação exata

Revisar o PR da branch `docs/phase-0-brand` (`docs/brand/`). Aprovado → merge → abrir a branch `docs/phase-1-research` e começar por `docs/research/owasp-top-10.md`.

## Feito

| Data | Entrega | Referência |
|---|---|---|
| 2026-09-19 | Plano mestre das Fases 0–9 aprovado | — |
| 2026-09-19 | Nome escolhido: **Cajui** | `docs/brand/naming.md` |
| 2026-09-19 | Repositório criado (privado), `.gitignore`, `.gitattributes`, `.editorconfig` | commit `chore: bootstrap repository` |

## Em andamento

| Branch | O que é | Onde parei |
|---|---|---|
| `docs/phase-0-brand` | Identidade mínima: pesquisa de nome, conceito de logo, paleta semente, posicionamento e voz | aguardando revisão |

## Roteiro

| Fase | Entrega | Checkpoint | Estado |
|---|---|---|---|
| 0 | Nome e identidade (`docs/brand/`) | sim | em revisão |
| 1 | Pesquisa (`docs/research/`): 10 fontes + literatura de UX financeira | não | a fazer |
| 2 | Especificação funcional (`docs/spec/`) | sim | a fazer |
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
| 2026-09-19 | Barra de qualidade de UX: alto padrão — microcopy, tom de voz, paleta e iconografia (com 3D onde couber) tratados como entregáveis, não acabamento. |

## Decisões pendentes

| Fase | Pergunta |
|---|---|
| 2 | Compra parcelada no cartão entra no orçamento pela data da compra ou pelo mês da fatura? |
| 2 | Sobra de vale alimentação acumula para o mês seguinte ou zera? |
| 2 | A semana do limite semanal é a de calendário ou uma fatia do mês? |
| 3 | Déficit em vermelho (padrão de mercado) ou neutro informativo com ênfase na ação? |
| 4 | Meta de Lighthouse ≥ 90 no Flutter Web: confirmar com medição no spike antes de assumir. |
