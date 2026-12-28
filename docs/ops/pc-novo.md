# Continuar o Cajui em um computador novo

O código está todo no GitHub. O que **não** está, de propósito, é o que é segredo ou pessoal: sem isso o projeto compila e roda, mas o APK novo não instala por cima do antigo e não há como entrar no servidor.

## O que fica fora do GitHub

| O quê | Onde fica no Windows | O que acontece sem ele |
|---|---|---|
| Chave que assina os APKs | `~\.android\debug.keystore` | O Android recusa o APK novo por cima do instalado. A saída é desinstalar, o que apaga os dados do aparelho |
| Chave de SSH e o túnel pela 443 | `~\.ssh` e `%LOCALAPPDATA%\Cajui` | Não se entra na VM, nem para atualizar o servidor |
| Chave de acesso, chave dos dados e segredo do autenticador | `~\Documents\Cajui\chave` | O APK nasce sem servidor, e os backups não podem ser lidos |
| Chave da DeepSeek | `~\.cajui\cajui.env` | O servidor local responde só com as regras; o da VM tem a cópia dele |
| Backups do registro | `~\Documents\Cajui\backup` | A VM ainda guarda os dela |

## Antes de formatar

1. Copie a pasta do pacote para **fora do computador** (pendrive, HD externo ou nuvem pessoal). Ela tem segredos: não mande por mensagem nem deixe em pasta compartilhada.
2. No lugar para onde copiou, rode a conferência. Ela compara cada arquivo com a soma gravada na criação do pacote:

```powershell
powershell -ExecutionPolicy Bypass -File .\RESTAURAR.ps1 -Conferir
```

## No computador novo

1. Instale o Git, o GitHub CLI, o JDK 21, o Android Studio (com o SDK 36) e o Flutter **na mesma versão da esteira** (`FLUTTER_VERSION`, em `.github/workflows/ci.yml`), em `C:\dev\flutter`.
2. Entre no GitHub e baixe o repositório **neste caminho**, de que as configurações dependem:

```powershell
gh auth login
```

```powershell
git clone https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal.git C:\dev\cajui_financeiro\assistente_financeiro_pessoal
```

3. Dentro da pasta do pacote, coloque os arquivos no lugar. O que já existir diferente é guardado ao lado, com `.antes` no nome:

```powershell
powershell -ExecutionPolicy Bypass -File .\RESTAURAR.ps1
```

4. Na raiz do repositório, baixe as dependências e confira:

```powershell
flutter pub get
```

```powershell
flutter analyze
```

5. Confira o acesso ao servidor. A resposta esperada é o nome da máquina:

```powershell
. .\scripts\servidor-acesso.ps1; ssh (Get-CajuiMaquina) hostname
```

6. Gere o APK de uso com `.\scripts\apk.ps1 -Release`. Antes de instalar, confira que a assinatura é a mesma: o SHA-256 do certificado tem que começar com `03:06:3D:A7`.

```powershell
keytool -list -keystore $HOME\.android\debug.keystore -storepass android
```

Daí em diante, o trabalho continua pelo [PROGRESS.md](../../PROGRESS.md), e a operação do servidor pelo [runbook](runbook.md).
