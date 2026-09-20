# Backlog

Tudo o que ficou pendente entra aqui com contexto suficiente para ser retomado por quem não estava presente. Não existe `TODO` solto no código: se não dá para resolver agora, vira item nesta lista.

Formato: `ID · fase em que deve ser resolvido · descrição · por que importa`.

## Abertos

| ID | Fase | Item | Contexto |
|---|---|---|---|
| BL-001 | 8 | Ler o preço atual da DeepSeek na página oficial | A tentativa de leitura automática de `api-docs.deepseek.com/quick_start/pricing` em 2026-09-19 devolveu outra página. Nenhum preço foi assumido no plano. Tentar pelo navegador e registrar data e valores (cache hit, cache miss, saída, desconto fora de pico). |
| BL-002 | 4 | Spike: Flutter Web + Lighthouse | Flutter Web renderiza em canvas com runtime de vários MB; a meta de ≥ 90 nas quatro categorias é o maior risco da definição de pronto. Medir com build `--wasm`, shell HTML e semântica ligada, no preset desktop, antes de fechar a ADR-013. |
| BL-003 | 4 | Spike: compilação cruzada Dart para `linux/arm64` | Validar `dart compile exe --target-os linux --target-arch arm64` a partir do Windows e rodar o binário numa instância ARM. Alternativa: compilar na própria instância ou em runner ARM do GitHub Actions. |
| BL-004 | 4 | Spike: intent de compartilhamento + ML Kit em aparelho real | Comparar plugin pronto com um platform channel próprio em Kotlin (`ACTION_SEND` e `ACTION_SEND_MULTIPLE` para `image/*`, `application/pdf`, `text/plain`). Decide a ADR-006. |
| BL-005 | 4 | Escolher extração de texto e rasterização de PDF com licença livre | ML Kit só lê imagem. Precisa de: (a) leitura da camada de texto do PDF; (b) rasterização de página para OCR quando não houver texto. Descartar pacotes com licença comercial restritiva. |
| BL-006 | 4 | Definir login na web (ampliado pela BL-011) | `flutter_secure_storage` não é seguro no navegador. Comparar pareamento por QR a partir do Android autenticado com WebAuthn (ADR-008). |
| BL-007 | 4 | Hostname gratuito para o backend com TLS | Sem domínio comprado, o backend precisa de um nome para o Let's Encrypt. Avaliar DNS dinâmico gratuito e o rewrite `/api/*` na Vercel para manter mesma origem (ADR-011). |
| BL-008 | 6 | Instalar Android SDK e validar `flutter doctor` | `ANDROID_HOME` não está definido na máquina de desenvolvimento. |
| BL-009 | 3 | Avaliar motor de áudio de baixa latência | Som de toque atrasado destrói o efeito desejado. Medir latência de `flutter_soloud` contra `audioplayers` em Android e web (ADR-016). |
| BL-010 | 3 | Definir pipeline de ícones 3D | Ícones-herói em 3D para onboarding, estados vazios e conquistas. Decidir entre imagem pré-renderizada, Rive ou Lottie, medindo custo de frame; só assets com licença livre ou de autoria própria. |
| BL-011 | 4 | Definir a autenticação do modo consulta na web | É o maior buraco apontado pela pesquisa (Top 10 A01/A07; ASVS 6.1.3 e 6.3.4; WCAG 3.3.8). Substitui e amplia a BL-006. Opções a comparar: pareamento por QR a partir do Android autenticado, passkey (WebAuthn, com `rpId` preso ao domínio) e a autenticação da própria Vercel como camada extra. Ver `docs/research/owasp-asvs.md` e `mdn-web-docs.md`. |
| BL-012 | 4 | Autenticação Android com chave em hardware | `local_auth` devolve só um booleano; para contar como segundo fator (ASVS 6.3.3) a biometria precisa destravar uma chave no keystore que assina um desafio do servidor. Exige código de plataforma ou plugin específico — impacto em prazo (D-ASVS-06). |
| BL-013 | 5 | Registrar as exceções ao ASVS nível 2 | Gestão de segredos em cofre (13.3.1), log em sistema separado (16.4.3) e TLS entre serviços internos (12.3.3) não cabem em uma VM a custo zero. Documentar cada exceção com o controle compensatório e usar no README a redação "autoavaliado contra o ASVS 5.0.0 L2, com exceções listadas". |
| BL-014 | 4 | Destino externo e gratuito para o backup | Backup no mesmo disco não protege contra perda da instância. Precisa de destino fora da VM, a custo zero, com o arquivo cifrado antes de sair (Top 10 A09). |
| BL-015 | 4 | Formato do log cifrado e ordem de gravação | Não se anexa a um arquivo cifrado inteiro: decidir entre envelope cifrado por registro e reescrita. `temp + rename` garante um arquivo, não log + índice + snapshot: definir a ordem de gravação e o procedimento de recuperação após queda no meio (Top 10 A10). Entra na ADR-004/005. |
| BL-016 | 3 | Corrigir os furos de contraste da paleta | Medidos e conferidos: castanha tênue sobre areia funda 4,44:1; areia funda sobre areia 1,11:1 (campo precisa de contorno); anel de foco céu contra cajuí forte 1,01:1; vereda contra barro 1,12:1 (1,13:1 no escuro). Ajustar os tokens e atualizar `docs/brand/color.md`. |
| BL-017 | 3 | Classe `segurança` no catálogo de erros | Erro de login, sessão e pinning tem de ser vago de propósito (WCAG 3.3.3 abre a exceção; o ASVS exige). A regra "nenhum erro genérico" ganha essa exceção explícita, com mensagem que ainda diz o que o usuário pode fazer. |
| BL-018 | 3 | Veículo de erro que não some sozinho | Snackbar temporizado é barreira de acessibilidade. Definir o componente de erro persistente e reservar o aviso temporário para confirmações. |
| BL-019 | 4 | Protótipo de semântica do Flutter Web com leitor de tela | A semântica nasce desligada e a documentação não diz o que cada widget emite na web. Montar diálogo, dropdown, abas, switch, slider e tooltip, inspecionar o DOM e ouvir no NVDA. Medir o custo de `ensureSemantics()` no mesmo spike do Lighthouse (BL-002). |
| BL-021 | 4 | Política de cache e CSP para o build do Flutter | Os arquivos do build não têm hash no nome: nada de `immutable`. A CSP precisa permitir WebAssembly e o que o motor exigir; testar em modo Report-Only e hospedar localmente CanvasKit e fontes. Confirmar no spike. |
| BL-022 | 6 | Controles compensatórios do repositório privado gratuito | Sem proteção de branch, regras ou varredura de segredos no plano Free privado. Compensar com hooks (`pre-commit` com gitleaks, `commit-msg` validando Conventional Commits) via `core.hooksPath`, CI após o push, e varredura do histórico inteiro antes de abrir o repositório. CodeQL não cobre Dart: sai do plano. |
| BL-023 | 6 | Dividir o CI em leve (PR) e pesado (`main`) | Build Android, build web em wasm, job arm64 e Lighthouse em todo PR estouram os 2.000 minutos mensais da conta gratuita. |
| BL-024 | 3 | Revisar os efeitos de movimento contra a WCAG 2.2.2 | Contagem de número, cascata e herói em laço são conteúdo que se move sozinho: disparo único e curto, ou controle de pausa. |
| BL-025 | 4 | Emagrecer as fontes para caber no orçamento da web | Medido em 2026-09-20: Fraunces 246 KB + Geist 87 KB comprimidas = 333 KB, contra o teto de 200 KB da RNF-WEB-06. Caminho: recortar para Latin e fixar os eixos `SOFT` e `WONK` da Fraunces com o instanciador do fontTools; servir em WOFF2. Medir de novo no spike da web (BL-002). |
| BL-026 | 6 | Converter os sons de WAV para formato comprimido | Os 10 WAV somam 185 KB (152 KB comprimidos). Cabe no APK, mas pesa na web. Avaliar OGG/Opus contra a latência de decodificação no spike de áudio (BL-009). |

## Fechados

| ID | Fechado em | Resolução |
|---|---|---|
| BL-020 | 2026-09-19 | Decidido: a web usa `noindex`. A meta de Lighthouse vale para performance, acessibilidade e boas práticas; SEO é exceção documentada nos requisitos não-funcionais. |
