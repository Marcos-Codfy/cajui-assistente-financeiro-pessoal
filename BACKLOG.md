# Backlog

Tudo o que ficou pendente entra aqui com contexto suficiente para ser retomado por quem não estava presente. Não existe `TODO` solto no código: se não dá para resolver agora, vira item nesta lista.

Formato: `ID · fase em que deve ser resolvido · descrição · por que importa`.

## Abertos

| ID | Fase | Item | Contexto |
|---|---|---|---|
| BL-004 | 4 | Spike: intent de compartilhamento + ML Kit em aparelho real | Comparar plugin pronto com um platform channel próprio em Kotlin (`ACTION_SEND` e `ACTION_SEND_MULTIPLE` para `image/*`, `application/pdf`, `text/plain`). Decide a ADR-006. |
| BL-009 | 3 | Avaliar motor de áudio de baixa latência | Som de toque atrasado destrói o efeito desejado. Medir latência de `flutter_soloud` contra `audioplayers` em Android e web (ADR-016). |
| BL-010 | 3 | Definir pipeline de ícones 3D | Ícones-herói em 3D para onboarding, estados vazios e conquistas. Decidir entre imagem pré-renderizada, Rive ou Lottie, medindo custo de frame; só assets com licença livre ou de autoria própria. |
| BL-019 | 4 | Protótipo de semântica do Flutter Web com leitor de tela | A semântica nasce desligada e a documentação não diz o que cada widget emite na web. Montar diálogo, dropdown, abas, switch, slider e tooltip, inspecionar o DOM e ouvir no NVDA. Medir o custo de `ensureSemantics()` no mesmo spike do Lighthouse (BL-002). |
| BL-021 | 4 | Política de cache e CSP para o build do Flutter | Os arquivos do build não têm hash no nome: nada de `immutable`. A CSP precisa permitir WebAssembly e o que o motor exigir; testar em modo Report-Only e hospedar localmente CanvasKit e fontes. Confirmar no spike. |
| BL-022 | 6 | Controles compensatórios do repositório privado gratuito | Sem proteção de branch, regras ou varredura de segredos no plano Free privado. Compensar com hooks (`pre-commit` com gitleaks, `commit-msg` validando Conventional Commits) via `core.hooksPath`, CI após o push, e varredura do histórico inteiro antes de abrir o repositório. CodeQL não cobre Dart: sai do plano. |
| BL-023 | 6 | Dividir o CI em leve (PR) e pesado (`main`) | Build Android, build web em wasm, job arm64 e Lighthouse em todo PR estouram os 2.000 minutos mensais da conta gratuita. |
| BL-024 | 3 | Revisar os efeitos de movimento contra a WCAG 2.2.2 | Contagem de número, cascata e herói em laço são conteúdo que se move sozinho: disparo único e curto, ou controle de pausa. |
| BL-025 | 4 | Emagrecer as fontes para caber no orçamento da web | Medido em 2026-09-20: Fraunces 246 KB + Geist 87 KB comprimidas = 333 KB, contra o teto de 200 KB da RNF-WEB-06. Caminho: recortar para Latin e fixar os eixos `SOFT` e `WONK` da Fraunces com o instanciador do fontTools; servir em WOFF2. Medir de novo no spike da web (BL-002). |
| BL-026 | 6 | Converter os sons de WAV para formato comprimido | Os 10 WAV somam 185 KB (152 KB comprimidos). Cabe no APK, mas pesa na web. Avaliar OGG/Opus contra a latência de decodificação no spike de áudio (BL-009). |
| BL-028 | — | Abrir o registro pelo resumo, decifrando só a cauda | Medido em 2026-09-21: abrir 50 mil eventos decifrando tudo leva 2,4 s; 5 mil, 0,27 s. Hoje o registro inteiro é decifrado ao abrir. Gatilho para fazer: abertura acima de 1 s (cerca de 20 mil eventos, uns 10 anos de uso). O resumo guarda o último `seq` e o estado; a abertura confere a cadeia sem a chave e decifra só o que veio depois (ADR-004). |
| BL-027 | 7 | Publicar a gallery como peça de portfólio | O dono do produto quer mostrar o sample do design system. Endereço público gratuito junto do deploy da web (Vercel), build em wasm, sem dado real nas telas de exemplo. Depende de BL-025: a gallery pública precisa abrir rápido. Capturas e GIFs entram no README da Fase 9. |

## Fechados

| ID | Fechado em | Resolução |
|---|---|---|
| BL-001 | 2026-09-20 | Lido pelo navegador na página oficial: `deepseek-flash`, por milhão de tokens — entrada US$ 0,15 fora do pico e US$ 0,30 no pico (com cache: US$ 0,003 e US$ 0,006), saída US$ 0,60 e US$ 1,20. Pico: 01:00–04:00 e 06:00–10:00 UTC em dias úteis. Registrado na ADR-010 e em `docs/ops/guia-deepseek.md`; a estimativa com tokens medidos continua na Fase 8. |
| BL-008 | 2026-09-20 | Android SDK instalado em `C:\Android\sdk` (cmdline-tools, platform-tools, plataforma 36, build-tools 36.0.0), licenças aceitas com autorização do dono, `ANDROID_HOME` definido. `flutter doctor` sem pendências. |
| BL-002 | 2026-09-20 | Medido no spike A: performance 100, acessibilidade 100, boas práticas 81 (uma auditoria do motor do Flutter), primeiro quadro em 0,28 s. Relatório em `docs/architecture/spikes/web-lighthouse.md`; decisão na ADR-013. |
| BL-003 | 2026-09-20 | Medido no spike B: 6,4 s de compilação, 6,9 MiB, executado em contêiner arm64 emulado. A execução na VM ARM de verdade acontece no deploy da Fase 7. Relatório em `docs/architecture/spikes/server-arm64.md`; decisão na ADR-003. |
| BL-005 | 2026-09-20 | Decidido na ADR-007: todo PDF é rasterizado pelo `PdfRenderer` do Android e passa pelo mesmo OCR; nenhuma biblioteca de PDF de terceiros. |
| BL-006 | 2026-09-20 | Absorvido pelo BL-011 e decidido na ADR-008. |
| BL-007 | 2026-09-20 | Decidido na ADR-011: DNS dinâmico gratuito para o backend e reescrita de `/api/*` na Vercel para a web ficar na mesma origem. |
| BL-011 | 2026-09-20 | Decidido na ADR-008: web pareada por código de uso único gerado no celular, sessão em cookie `HttpOnly`, sem senha e só de leitura também no servidor. |
| BL-012 | 2026-09-20 | Decidido na ADR-008: par de chaves no Android Keystore, liberado por biometria a cada uso, assinando o desafio do servidor. |
| BL-013 | 2026-09-21 | Registradas em `docs/security/asvs-checklist.md`, cada uma com o controle compensatório: 13.3.1 (cofre de segredos), 16.4.3 (registro em sistema separado), 12.3.3 (TLS entre serviços internos) e 11.2.1 (biblioteca criptográfica validada). A redação "autoavaliado contra o ASVS 5.0.0 nível 2, com exceções listadas" fica para o README da Fase 9. |
| BL-014 | 2026-09-20 | Decidido nas ADR-005 e ADR-011: armazenamento de objetos gratuito mais cópia no computador do dono, com o arquivo cifrado com `age` antes de sair. |
| BL-015 | 2026-09-20 | Decidido nas ADR-004 e ADR-005: envelope cifrado por registro, cadeia de hash sobre a linha cifrada, `append` + `fsync`, e resumos por arquivo temporário + `rename`. |
| BL-016 | 2026-09-20 | Corrigido na Fase 3: os quatro pares foram ajustados na paleta e o teste automatizado de contraste cobre todo par em uso, nos dois temas. |
| BL-017 | 2026-09-20 | Feito na Fase 3: classe `segurança` no catálogo de erros (`E-AUTH-01` a `E-AUTH-04`), vaga de propósito. |
| BL-018 | 2026-09-20 | Feito na Fase 3: `CajuiNotice`, aviso persistente com a fórmula do guia de voz; nada de balão temporizado para erro. |
| BL-020 | 2026-09-19 | Decidido: a web usa `noindex`. A meta de Lighthouse vale para performance, acessibilidade e boas práticas; SEO é exceção documentada nos requisitos não-funcionais. |
