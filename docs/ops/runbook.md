# Runbook — o Cajui no ar

O que fazer para subir, atualizar e consertar o servidor. Escrito para ser lido às pressas, por alguém que não mexe nisso todo dia — inclusive você daqui a seis meses.

A infraestrutura que existe está em [infraestrutura-oracle.md](infraestrutura-oracle.md). O porquê de cada decisão está nas ADRs [004](../architecture/adr/ADR-004-registro-de-eventos-em-json.md), [005](../architecture/adr/ADR-005-criptografia-em-repouso-e-dbtool.md) e [011](../architecture/adr/ADR-011-hospedagem-a-custo-zero.md).

## O mapa, em cinco linhas

```
o app no celular  →  https://cajui-finance.duckdns.org  (TLS do Let's Encrypt)
                          ↓  Caddy, na porta 443
                     127.0.0.1:8080  ← o servidor do Cajui, que não é alcançável de fora
                          ↓
                     /var/lib/cajui   ← o registro de eventos, cifrado (ADR-005)
                     /etc/cajui/*.cred ← a chave da DeepSeek, cifrada pelo systemd
```

## Subir ou atualizar

O binário **não é compilado na VM**: ele sai da conferência do GitHub, que roda em Ubuntu x86_64 — a mesma arquitetura da VM. Um comando, no seu PC, faz as três etapas:

```powershell
.\scripts\servidor-atualizar.ps1
```

Ele pega o binário da **última conferência verde da `main`**, o kit de deploy (`scripts/` e `deploy/`) **do mesmo commit**, manda os dois para a VM e roda o deploy. Prefira sempre este caminho ao manual: `deploy.sh` instala o binário que você entregar a ele, sem perguntar de quando é. Foi assim que a VM passou horas servindo uma versão sem `/v1/devices` — o arquivo na pasta de casa era antigo, e o deploy rodou satisfeito.

À mão, se precisar:

```bash
gh run download <execução> --name cajui-server-linux-x64 --dir .
scp cajui-server ubuntu@cajui-finance.duckdns.org:~/
ssh ubuntu@cajui-finance.duckdns.org
sudo ~/cajui-deploy/scripts/deploy.sh ~/cajui-server
```

O `deploy.sh` cria o usuário de serviço, instala o binário, o serviço e o Caddy, sobe tudo e confere se responde — por dentro e pela internet. **Rodar de novo não muda nada**: é essa a propriedade que faz dele algo em que se confia num momento ruim.

### A ordem: servidor primeiro, app depois

Quando o contrato muda — campo novo, rota nova —, **o servidor sobe antes do APK**. O contrário tem dois custos, e o segundo não se desfaz: o servidor antigo recusa o pedido com campo que ele não conhece (`E-REQ-01`); e, pior, devolve o lançamento **sem** o campo novo, a descida o aceita como a versão em vigor, e o que só o app novo sabia guardar — os juros de uma compra parcelada, por exemplo — some do celular e, no envio seguinte, do servidor também.

Os dois celulares recebem o mesmo APK, um logo depois do outro.

### O APK de uso só sai depois de aberto num celular

`scripts/apk.ps1 -Release` gera o APK de uso, instala no celular ligado por cabo e guarda a cópia. **Antes de entregá-lo, abre-se o app nesse celular**: o APK de uso passa pelo encolhedor de código, o de desenvolvimento não, e um defeito que só existe no encolhido não aparece em teste nenhum nem na esteira (BL-067). Já aconteceu, em 29/09 — o app fechava ao abrir. A conferência mínima: abre, mostra o painel com o que já estava lançado, e lê um comprovante compartilhado da galeria.

A tela do Cajui não se deixa fotografar (T-07). Para conferir o que está escrito nela pelo cabo, lê-se a árvore de acessibilidade: `adb shell uiautomator dump`.

## A chave da casa (ADR-020)

Um segredo só, o mesmo em todos os aparelhos do dono. Nasce no PC, nunca passa pelo chat:

1. `.\scripts\chave-de-api.ps1` — cria `Documentos\Cajui\chave\cajui-chave-da-casa.txt` (uma vez; não sobrescreve).
2. `.\scripts\servidor-atualizar.ps1 -ChaveDaCasa` — leva o arquivo à VM; o `deploy.sh` o cifra em `/etc/cajui/cajui-access-key.cred`, põe o complemento `20-casa.conf` no serviço e **destrói o arquivo em claro**.
3. `.\scripts\apk.ps1 -Release` — compila o APK com a chave dentro. Instalar é entrar.
4. Na web, colar a chave uma vez em "Entrar"; ela fica no navegador até sair.

**Trocar a chave:** apagar o arquivo, rodar os três scripts de novo, instalar o APK novo nos dois celulares e colar a nova na web. Até lá o APK velho não entra.

**Conferir:** `curl -fsS -H "Authorization: Bearer <chave>" https://cajui-finance.duckdns.org/v1/head` responde `{"seq":N,"ledgerSeq":M}`; sem a chave, 401. O `ledgerSeq` é o que os aparelhos perguntam a cada 20 segundos para saber se há o que descer (ADR-024).

**Cadastro de aparelho não existe mais** (ADR-024): o subcomando `enroll` e as rotas de cadastro saíram. Celular com APK anterior a 07/10 não sincroniza com o servidor de 11/10 em diante — instale o APK novo antes. Na ordem de um deploy com as duas partes: **servidor primeiro, APK depois** — o servidor antigo recusa o carimbo `definedAt` que o APK novo manda no cartão e na categoria.

## A chave da DeepSeek

Ela entra **uma vez**, direto na VM, e vira credencial cifrada presa àquela máquina. Nunca existe em variável de ambiente nem em arquivo em claro:

```bash
sudo systemd-ask-password "chave da DeepSeek:" | \
  sudo systemd-creds encrypt --name=cajui-deepseek-key - \
  /etc/cajui/cajui-deepseek-key.cred
sudo systemctl restart cajui-server
```

Sem ela o servidor sobe do mesmo jeito: classifica só pelas regras locais, e o assistente diz que está fora do ar. **Nada quebra por falta de IA** — essa é a regra RN-752.

## SSH em rede que fecha a porta 22

Escola, trabalho e hotel costumam bloquear a 22 e deixar passar só a 443. O Cajui aceita SSH **também por dentro do HTTPS**: o Caddy entrega um caminho secreto ao `wstunnel`, que leva ao `sshd` local. A chave de SSH continua obrigatória; o túnel só muda o caminho. Não usamos `sslh` na 443 porque o Caddy deixaria de ver o IP real de quem chega.

**Preparar, uma vez** (de uma rede com a porta 22 aberta):

```powershell
.\scripts\ssh-443.ps1                                  # PC: segredo, wstunnel.exe e o apelido cajui-443
.\scripts\servidor-atualizar.ps1 -Run <id> -SshPorHttps   # leva o segredo à VM
```

**Usar**: `ssh ubuntu@cajui-443`. Os scripts `servidor-atualizar.ps1` e `backup-baixar.ps1` escolhem sozinhos: porta 22 se ela abre, túnel se não.

O segredo fica em `Documentos\Cajui\chave\ssh-tunel.txt` (guarde junto das outras chaves), em `/etc/cajui/ssh-tunnel.env` (root) e no trecho `/etc/caddy/cajui-ssh-tunnel.conf`; os acessos a esse caminho não entram no registro do Caddy. Perdeu o segredo? Apague o arquivo, rode os dois comandos de novo e a VM troca o caminho.

## Está de pé?

```bash
curl -fsS https://cajui-finance.duckdns.org/health     # {"status":"ok"}
sudo systemctl status cajui-server
sudo journalctl -u cajui-server -n 50 --no-pager
```

O `/health` não é autenticado e **não conta nada** da casa: nem versão, nem se a IA está ligada, nem quantos lançamentos existem.

### O vigia

`cajui-watch.timer` pergunta a cada minuto se o servidor responde em `/health`. Depois de três falhas seguidas, reinicia o serviço; uma resposta boa zera a contagem. Ele cobre o caso em que o processo continua vivo, mas parou de responder, que o `systemd` sozinho não percebe.

```bash
systemctl list-timers cajui-watch.timer
sudo journalctl -u cajui-watch.service --since today
```

## Quando dá errado

| Sintoma | O que olhar | Conserto |
|---|---|---|
| `/health` não responde de fora, mas responde por dentro | Caddy | `sudo systemctl status caddy` e `sudo journalctl -u caddy -n 50`. Certificado novo leva alguns minutos |
| Certificado não emite | O DuckDNS aponta para o IP certo? A porta 80 está aberta na Security List **e** no `iptables`? | `dig +short cajui-finance.duckdns.org` e `sudo iptables -L INPUT -n` |
| Serviço reiniciando em laço | `journalctl -u cajui-server -n 80` | Quase sempre é o registro de eventos sem permissão: `/var/lib/cajui` é do usuário `cajui`, modo 700 |
| O IP público mudou | A VM foi parada e ligada | O DuckDNS precisa ser atualizado; o nome é que vale, nunca o IP |
| A VM sumiu do painel | Recolhimento por ociosidade (conta Always Free) | Recrie a VM, rode o deploy e restaure o backup. Por isso a conta virou pagamento por uso |
| A IA parou de responder | Crédito da DeepSeek, ou o disjuntor aberto depois de falhas seguidas | `curl -H "Authorization: Bearer <chave>" https://api.deepseek.com/user/balance`. O app continua funcionando sem ela |

## Ler o registro cifrado, sem `cat`

O arquivo é cifrado: `cat` mostra ruído. Quem lê é o `dbtool`, embutido no
mesmo executável (ADR-005), e ele **só lê**:

```bash
# a credencial chega do mesmo jeito que chega ao serviço
sudo systemd-run --pipe --quiet   --property=LoadCredentialEncrypted=cajui-data-key:/etc/cajui/cajui-data-key.cred   /opt/cajui/cajui-server db verify /var/lib/cajui
```

`verify` percorre a cadeia de hash e aponta o registro exato em que ela
quebra. `cat` mostra os eventos, `export` os despeja em JSON. O `sudo` é de
propósito: ler dado financeiro deixa rastro no diário do sistema.

## Backup e restauração

O registro de eventos já nasce cifrado (ADR-005), e o backup copia o arquivo como está. O `cajui-backup.timer` roda todo dia e guarda trinta dias em `/var/backups/cajui`.

**A cópia sai da máquina por dois caminhos, e nenhum custa:**

| Caminho | Como | O que precisa |
|---|---|---|
| O computador do dono **vem buscar** | `.\scripts\backup-baixar.ps1`, à mão ou agendado | Nada: usa a chave de SSH que já existe. Não cria nada na Oracle |
| O balde `cajui-backup` do Object Storage | O próprio `cajui-backup.sh` envia, quando existe `/etc/cajui/backup-url` | Um **endereço de escrita** (*pre-authenticated request*) criado pelo dono no console. Quem tem o endereço só grava: não lê, não lista, não apaga |

O endereço do balde é segredo, e nunca aparece no diário do sistema — nem no sucesso, nem na falha. Os backups têm 13 KB cada; um ano deles cabe mil vezes nos 10 GB gratuitos.

### A chave dos dados

A chave que cifra o registro nasce na VM e fica cifrada pelo `systemd`, **presa àquela máquina**. Se a VM se perder, a chave vai junto — e todo backup vira ruído. Por isso o dono guarda uma cópia dela fora da VM, no gerenciador de senhas:

```bash
sudo systemd-creds decrypt --name=cajui-data-key /etc/cajui/cajui-data-key.cred -
```

Quem roda é o dono, no terminal dele — ou o comando sai direto para um arquivo no computador dele, sem passar por tela nenhuma (`ssh … | Set-Content`), que foi como se fez em 30/09. A chave nunca entra em conversa nem em repositório; no computador, fica **fora da pasta dos backups**, e a cópia no gerenciador de senhas continua sendo a recomendada.

### Se a VM sumir

Há dois jeitos de voltar, e o primeiro nem precisa de backup:

1. **Pelos celulares.** Cada celular tem o livro inteiro. VM nova, `deploy.sh`, cadastrar os aparelhos de novo, e o primeiro envio de cada um devolve tudo ao servidor — ele se completa sozinho (ADR-019).
2. **Pelo backup**, quando nenhum celular sobrou. A máquina nova tem de **nascer com a chave guardada**: se o deploy rodar antes sem ela, cria uma chave nova, e a guardada passa a ser recusada — de propósito, em vez de ignorada calada.

```powershell
# no computador: leva o binário e o kit, e NÃO instala
.\scripts\servidor-atualizar.ps1 -SoCopiar
```

```bash
# na VM: a chave entra colada, sem passar pelo histórico do terminal
sudo install -m 600 /dev/stdin /root/chave.txt        # cole a chave, Enter, Ctrl+D
sudo CAJUI_DATA_KEY_FILE=/root/chave.txt \
  /home/ubuntu/cajui-deploy/scripts/deploy.sh /home/ubuntu/cajui-server

# o registro vazio que o serviço criou sai, e o do backup entra inteiro
sudo systemctl stop cajui-server
sudo rm -rf /var/lib/cajui
sudo tar -xzf cajui-AAAA-MM-DD.tar.gz -C /var/lib
sudo chown -R cajui:cajui /var/lib/cajui

# confere a cadeia com a chave ANTES de subir
sudo systemd-run --pipe --quiet \
  --property=LoadCredentialEncrypted=cajui-data-key:/etc/cajui/cajui-data-key.cred \
  /opt/cajui/cajui-server db verify /var/lib/cajui
sudo systemctl start cajui-server
```

O deploy confere a chave antes de aceitá-la (são 44 caracteres) e só destrói o arquivo em claro depois de o serviço subir com ela.

**Restauração que nunca foi ensaiada não é backup**: `scripts/ensaio-backup.sh` faz o caminho inteiro numa pasta temporária, sem tocar nos dados de verdade.

## O que já está no ar (22/09/2026)

O servidor **está de pé** em `https://cajui-finance.duckdns.org`, com certificado do Let's Encrypt emitido e renovação automática pelo Caddy. `GET /health` responde `{"status":"ok"}`. A chave da DeepSeek está cifrada na máquina e o assistente **responde de verdade**: cadastro, desafio assinado, sessão e pergunta foram exercitados ponta a ponta contra a produção, e os aparelhos de teste foram revogados em seguida.

Três coisas mordidas no caminho, que valem para a próxima vez:

- **A credencial da IA não pode ser obrigatória na unidade.** Credencial declarada e ausente faz o systemd recusar a subir o serviço inteiro (`status=243/CREDENTIALS`). Ela entra por um complemento em `cajui-server.service.d/10-ia.conf`, que o `deploy.sh` põe **só quando o arquivo existe**.
- **A ordem das regras do `iptables` importa.** As regras de 80 e 443 estavam **depois** do `REJECT` final da cadeia `INPUT`, então nunca eram alcançadas — e o Let's Encrypt não conseguia validar o domínio. Foram movidas para antes do `REJECT` e salvas com `netfilter-persistent save`.
- **Servidor no ar não quer dizer servidor atualizado.** O `/health` responde igual em qualquer versão — de propósito, para não contar nada a quem pergunta de fora. A consequência é que só um teste de rota real revela binário velho. Daí o `servidor-atualizar.ps1`, que tira a escolha do binário das mãos de quem está com pressa.

## O que ainda falta (Fase 7)

- O dono guardar a chave dos dados no gerenciador de senhas, e criar o endereço de escrita do balde — os dois pelo guia dele.
- A VM pede reinício desde a última leva de atualizações (`*** System restart required ***`). Fora do horário de uso: `sudo reboot`, e o serviço volta sozinho.
