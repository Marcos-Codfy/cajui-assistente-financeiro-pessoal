# Progresso

Registro vivo do projeto. Atualizado ao fim de cada passo e **antes** de começar qualquer tarefa longa, para que o trabalho possa ser retomado de onde parou sem depender de memória.

## Fase atual

**Fase 3 — Design system e sample navegável** · entregue no PR #4, **aguardando aprovação no checkpoint**. Nada da Fase 4 começa antes disso.

## Como retomar

1. `git status` e `git log --oneline -5` na branch `feat/design-system`.
2. Ir à lista abaixo: o trabalho continua no **primeiro item desmarcado**. Item marcado tem commit; item desmarcado com arquivos no disco está pela metade — conferir o que existe antes de refazer.
3. Comandos úteis: `export PATH="/c/dev/flutter/bin:$PATH"` · `flutter analyze` e `flutter test` dentro de `packages/design_system` · `flutter run -d chrome` dentro de `packages/design_system/gallery`.

## Lista de verificação da Fase 3

Cada item termina num commit. Marcar aqui no mesmo commit, ou no seguinte.

### Fundação
- [x] **F3-01** Workspace pub na raiz e `analysis_options.yaml` estrito
- [x] **F3-02** Pacote `packages/design_system` criado e compilando
- [x] **F3-03** Fontes empacotadas (Fraunces, Geist) e `assets/CREDITS.md`

### Tokens
- [x] **F3-04** Tokens primitivos: paleta (com BL-016 corrigido), espaçamento, raio, elevação, duração, curva
- [x] **F3-05** Tokens semânticos (claro e escuro). Os tokens de componente nascem junto de cada componente, em F3-08 a F3-11
- [x] **F3-06** Teste automatizado de contraste (RNF-A11Y-02) e `docs/brand/color.md` atualizado
- [x] **F3-07** Escala tipográfica e `CajuiTheme`

### Componentes, cada um com todos os estados
- [x] **F3-08** Ação: botão, botão de ícone, chip, chave — sobre a base `CajuiPressable` (estados, mola, teclado, semântica, alvo de 48 dp), `FocusRing`, `CajuiFeedback` e `CajuiIcon` com 16 ícones de traço. Testes em `test/components/action_components_test.dart`; ambiente de teste em `test/support/host.dart`
- [x] **F3-09** Conteúdo: cartão, linha de lista, valor monetário (com `BrlFormatter`), medidor, indicador de confiança. Testes em `test/components/content_components_test.dart`
- [x] **F3-10** Entrada: campo de texto, campo de valor (com `CentsInputFormatter`), campo de escolha e lista de opções, todos sobre `CajuiFieldFrame`. Testes em `test/components/field_components_test.dart`
- [x] **F3-11** Estado: `CajuiNotice` (aviso persistente com a fórmula do guia de voz), estado vazio, esqueleto, carregando, e o ícone-herói `CajuiHeroFruit` em vetor. Testes em `test/components/state_components_test.dart`

### Movimento e som
- [x] **F3-12** Movimento: `MotionLevelResolver` (sistema > medição > preferência), `FrameBudgetWindow` + `FrameBudgetMonitor` (RNF-PERF-02), `CajuiEntrance` (cascata) e `CajuiCountUp`. Testes em `test/motion/motion_test.dart`
- [x] **F3-13** Som: 10 sons sintetizados por `tool/sound/build_sounds.py` (semente fixa), token `CajuiSound`, `SoundSettings` (som nasce desligado), porta `SoundPlayer` + `AudioplayersSoundPlayer`, e `SoundAndHapticFeedback` (som e toque juntos, velocidade variando a cada disparo). Testes em `test/sound/sound_feedback_test.dart`

### Gallery (o sample navegável)
- [x] **F3-14** Casca navegável (`GalleryApp` → `GalleryShell`: menu lateral em tela larga, chips em tela estreita; `GalleryController` guarda tema, versão da falta do mês, movimento e som) e páginas Cores, Contraste (ao vivo, via `ContrastAudit`), Tipografia e Espaço/raio/sombra. Página nova = um valor em `GalleryDestination` + um caso no `switch` de `gallery_shell.dart`. Teste de fumaça em `gallery/test/gallery_smoke_test.dart`. Para ver: `flutter build web` na gallery e servir `build/web` (config `gallery` em `.claude/launch.json`, porta 5180)
- [x] **F3-15** Páginas de componentes com todos os estados, em `gallery/lib/src/pages/components/`: Ação, Conteúdo, Campos e Estados. Cada exemplar é um `GallerySpecimen` com o nome do estado escrito. O teste de fumaça usa tempo fixo (`_settle`) porque há animação em laço
- [x] **F3-16** Telas de estado, em `gallery/lib/src/pages/screens/`: Painel (10 estados), Captura (17, texto de `sharing-flow.md`), Fatura (9), Fechamento (9), Dívidas (7) e Assistente (10). Base em `shared/` (`ScreenStatePage` = seletor de estado + `PhoneFrame`; `MockScreen`; `CommonVariants` = carregando/erro/sem rede; `StatCard`). Tela nova = pasta com `<tela>_page.dart` devolvendo um `ScreenStatePage`, mais o destino em `GalleryDestination`. O teste de fumaça percorre todo estado de toda tela
- [x] **F3-17** Falta do mês em vermelho × em "barro", lado a lado: página "Falta: barro × vermelho" no grupo Decisões (`screens/shortfall/shortfall_compare_page.dart`). Mostra o fechamento com falta duas vezes, cada uma sob um `CajuiTheme` que só troca o `ShortfallStyle`, com o contraste medido ao vivo
- [x] **F3-18** Mesa de som (`pages/senses/sound_desk_page.dart`: cada som com timbre, uso, duração e botão Tocar, que toca direto pelo `SoundPlayer` do `GalleryScope`; preferências de som e volume) e mesa de movimento (`motion_desk_page.dart`: nível de qualidade, pistas de curva e duração em `curve_track.dart`, cascata e contagem de número)

### Documentos e verificação
- [x] **F3-19** `docs/spec/error-catalog.md`: 45 códigos (os 36 provisórios + 9 novos), 12 classes, formato do erro na API, regras de redação e rastreabilidade. Conferido por script: nenhum código provisório ficou de fora, nenhuma referência pendurada. Os textos da gallery (assistente, captura) batem com o catálogo
- [x] **F3-20** `docs/design/`: `README.md` (regra de fonte única, como ver a gallery, garantias por teste, como acrescentar), `tokens.md`, `components.md` e `performance-budget.md` com tamanhos medidos. A medição achou as fontes acima do teto da web (333 KB contra 200 KB): BL-025. Sons em WAV: BL-026
- [x] **F3-21** Verificador próprio em `tool/code_metrics` (pacote do workspace, sobre `package:analyzer`, só sintático): ≤ 300 linhas/arquivo, ≤ 30 linhas/função, ≤ 3 níveis de bloco de controle, 1 tipo público/arquivo. Em teste, `main` não tem limite de linhas. Rodar da raiz: `dart run tool/code_metrics/bin/check.dart` (sai com 1 se houver violação). Achou 8 funções de 31 a 37 linhas; todas corrigidas — 138 arquivos, zero violações
- [x] **F3-22** `flutter analyze` limpo na raiz; testes passando (60 no pacote, 7 na gallery, 10 no verificador); verificador de tamanho sem violações; `flutter build web` da gallery sem erro, console do navegador limpo, os 10 sons carregando (200). Conferência visual no navegador embutido: Cores, Ação e Painel no tema claro, e Painel/Erro no tema escuro. As demais páginas ficaram cobertas pelo teste de fumaça (toda página, todo estado de tela) — o painel do navegador para de desenhar com a janela oculta, então a volta completa de olho fica para o checkpoint
- [x] **F3-23** PR aberto: https://github.com/Marcos-Codfy/cajui/pull/4 — **parado no checkpoint**, esperando a aprovação do dono do produto (design system, falta do mês em barro × vermelho, sons). Aprovado: `gh pr merge 4 --merge --delete-branch --subject "feat(design-system): design system, gallery e catálogo de erros (Fase 3)"`, registrar as decisões abaixo e abrir a Fase 4

## Feito

| Data | Entrega | Referência |
|---|---|---|
| 2026-09-19 | Plano mestre das Fases 0–9 aprovado | — |
| 2026-09-19 | Marca aprovada: nome, plataforma, voz, logo, paleta, tipografia, iconografia, movimento e som | PR #1, `ea205fa` |
| 2026-09-19 | Pesquisa: 10 fontes + 26 referências de UX financeira; 221 decisões rastreáveis | PR #2, `eba0775` |
| 2026-09-20 | Especificação aprovada: 345 regras, 65 casos de uso, 134 requisitos não-funcionais | PR #3, `cba661f` |

## Roteiro

| Fase | Entrega | Checkpoint | Estado |
|---|---|---|---|
| 0 | Nome e identidade (`docs/brand/`) | sim | **concluída** |
| 1 | Pesquisa (`docs/research/`) | não | **concluída** |
| 2 | Especificação funcional (`docs/spec/`) | sim | **concluída** |
| 3 | Design system e sample navegável (gallery Flutter) | sim | em andamento |
| 4 | Arquitetura (`docs/architecture/`): C4, ADRs e 3 spikes medidos | sim | a fazer |
| 5 | Segurança (`docs/security/`): STRIDE e ASVS nível 2 — contínua | não | a fazer |
| 6 | Implementação em 14 passos | não | a fazer |
| 7 | Deploy: Oracle Cloud (ARM), Vercel, APK assinado | não | a fazer |
| 8 | Estimativa de custo da IA (`docs/ops/ai-cost-estimate.md`) | não | a fazer |
| 9 | README de portfólio | não | a fazer |

## Bloqueios

Nenhum no momento. A gallery roda no Chrome, sem depender do Android SDK.

Pré-requisitos ainda não atendidos (só bloqueiam a Fase 6):

- Android SDK não instalado (`ANDROID_HOME` indefinido).
- Aparelho Android físico com depuração USB.
- Contas: Oracle Cloud, DeepSeek, Vercel.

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

## Decisões pendentes

| Fase | Pergunta |
|---|---|
| 3 | Falta do mês em vermelho (padrão de mercado) ou em "barro" neutro com ênfase na ação? As duas versões lado a lado na gallery (F3-17). |
| 3 | Aprovar cada som na mesa de som (F3-18). |
| 4 | Meta de Lighthouse ≥ 90 no Flutter Web: confirmar com medição no spike, com a semântica ligada. |
| 4 | Autenticação do modo consulta na web (BL-011). |
