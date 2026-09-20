# Progresso

Registro vivo do projeto. Atualizado ao fim de cada passo e **antes** de começar qualquer tarefa longa, para que o trabalho possa ser retomado de onde parou sem depender de memória.

## Fase atual

**Fase 2 — Especificação funcional** · completa, aguardando aprovação (checkpoint).

## Próxima ação exata

Revisar o PR da branch `docs/phase-2-spec`. O ponto de entrada é [`docs/spec/README.md`](docs/spec/README.md), que lista as **18 propostas de modelagem a validar**.

Aprovado → merge do PR → abrir a branch `feat/design-system` e começar a Fase 3 por `packages/design_system` (tokens primitivos, semânticos e de componente), corrigindo antes os quatro furos de contraste da paleta (BL-016).
Pedidos de ajuste → aplicar na mesma branch; toda regra alterada mantém o identificador, e regra retirada fica na tabela como revogada.

## Feito

| Data | Entrega | Referência |
|---|---|---|
| 2026-09-19 | Plano mestre das Fases 0–9 aprovado | — |
| 2026-09-19 | Nome escolhido: **Cajui** | `docs/brand/naming.md` |
| 2026-09-19 | Repositório privado criado; `.gitignore`, `.gitattributes`, `.editorconfig` | `main` |
| 2026-09-19 | Marca aprovada: plataforma, voz e microcopy, logo (8 variantes geradas por script), paleta com contraste medido, tipografia, iconografia com estudo 3D, movimento e som, prancha visual | PR #1, `ea205fa` |
| 2026-09-19 | Pesquisa: 10 fontes normativas lidas + 26 referências de UX financeira com DOI conferido; 221 decisões rastreáveis; 21 pontos em que a pesquisa muda o plano | PR #2, `eba0775` |
| 2026-09-20 | Especificação: problema, glossário, 345 regras de negócio, modelo de dados, persona e 9 jornadas, 65 casos de uso com critérios de aceite, fluxo de compartilhamento, retorno periódico, assistente, 134 requisitos não-funcionais | branch `docs/phase-2-spec` |

## Em andamento

| Branch | O que é | Onde parei |
|---|---|---|
| `docs/phase-2-spec` | Especificação funcional em `docs/spec/` | Completa; aguardando revisão no PR |

## Roteiro

| Fase | Entrega | Checkpoint | Estado |
|---|---|---|---|
| 0 | Nome e identidade (`docs/brand/`) | sim | **concluída** |
| 1 | Pesquisa (`docs/research/`): 10 fontes + literatura de UX financeira | não | **concluída** |
| 2 | Especificação funcional (`docs/spec/`) | sim | em revisão |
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
| 2026-09-19 | **Cartão de crédito (híbrido):** compra à vista entra na data da compra e abate o limite da semana na hora; compra parcelada entra parcela a parcela, no mês em que cada uma vence, com o total comprometido sempre visível. Pagar a fatura nunca é despesa nova. |
| 2026-09-19 | **Vale alimentação acumula:** a sobra passa para o mês seguinte, espelhando o saldo real do cartão do vale. |
| 2026-09-19 | **Semana do limite semanal:** de calendário (segunda a domingo), com o limite recalculado a cada semana a partir do que resta do variável no mês. |
| 2026-09-19 | **Web com `noindex`:** nada do app aparece em buscadores. A meta de Lighthouse passa a ser ≥ 90 em performance, acessibilidade e boas práticas; SEO vira exceção documentada. |
| 2026-09-19 | Marca aprovada: símbolo (fruto + castanha em C), assinatura "Todo mês rebrota.", paleta do Cerrado, par Fraunces + Geist. |
| 2026-09-19 | Design system é fonte única: componentes e tokens vivem em `packages/design_system`, a gallery é a referência viva e o app só consome o pacote. Mudar a cor de todos os botões de ação = editar um token. Um lint próprio proíbe cor e widget Material cru em `app/`. |
| 2026-09-19 | Barra de qualidade de UX: alto padrão — microcopy, tom de voz, paleta e iconografia (com 3D onde couber) tratados como entregáveis, não acabamento. |

## Decisões pendentes

| Fase | Pergunta |
|---|---|
| 2 | As 18 propostas de modelagem marcadas com ⚑ em [`docs/spec/README.md`](docs/spec/README.md#para-validar-neste-checkpoint). |
| 2 | Redação da meta de segurança: "autoavaliado contra o ASVS 5.0.0 L2, com exceções listadas" (BL-013, RNF-SEC-01). |
| 3 | Falta do mês em vermelho (padrão de mercado) ou em "barro" neutro com ênfase na ação? As duas versões lado a lado. |
| 4 | Meta de Lighthouse ≥ 90 no Flutter Web: confirmar com medição no spike, com a semântica ligada, antes de assumir. |
| 4 | Autenticação do modo consulta na web: QR a partir do Android, passkey ou camada da Vercel (BL-011). |
