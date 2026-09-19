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
| BL-006 | 4 | Definir login na web | `flutter_secure_storage` não é seguro no navegador. Comparar pareamento por QR a partir do Android autenticado com WebAuthn (ADR-008). |
| BL-007 | 4 | Hostname gratuito para o backend com TLS | Sem domínio comprado, o backend precisa de um nome para o Let's Encrypt. Avaliar DNS dinâmico gratuito e o rewrite `/api/*` na Vercel para manter mesma origem (ADR-011). |
| BL-008 | 6 | Instalar Android SDK e validar `flutter doctor` | `ANDROID_HOME` não está definido na máquina de desenvolvimento. |
| BL-009 | 3 | Avaliar motor de áudio de baixa latência | Som de toque atrasado destrói o efeito desejado. Medir latência de `flutter_soloud` contra `audioplayers` em Android e web (ADR-016). |
| BL-010 | 3 | Definir pipeline de ícones 3D | Ícones-herói em 3D para onboarding, estados vazios e conquistas. Decidir entre imagem pré-renderizada, Rive ou Lottie, medindo custo de frame; só assets com licença livre ou de autoria própria. |

## Fechados

Nenhum ainda.
