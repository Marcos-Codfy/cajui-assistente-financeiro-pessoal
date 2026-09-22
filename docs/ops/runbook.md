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

Ele pega o binário da **última conferência verde da `main`**, manda para a VM e roda o deploy. Prefira sempre este caminho ao manual: `deploy.sh` instala o binário que você entregar a ele, sem perguntar de quando é. Foi assim que a VM passou horas servindo uma versão sem `/v1/devices` — o arquivo na pasta de casa era antigo, e o deploy rodou satisfeito.

À mão, se precisar:

```bash
gh run download <execução> --name cajui-server-linux-x64 --dir .
scp cajui-server ubuntu@cajui-finance.duckdns.org:~/
ssh ubuntu@cajui-finance.duckdns.org
sudo ~/cajui-deploy/scripts/deploy.sh ~/cajui-server
```

O `deploy.sh` cria o usuário de serviço, instala o binário, o serviço e o Caddy, sobe tudo e confere se responde — por dentro e pela internet. **Rodar de novo não muda nada**: é essa a propriedade que faz dele algo em que se confia num momento ruim.

## Cadastrar um aparelho

O código nasce **dentro da VM**, e vale uma vez, por dez minutos:

```bash
sudo /opt/cajui/cajui-server enroll /var/lib/cajui
```

No celular: **Assistente → Cadastrar este aparelho**, digitar o código, confirmar com a digital. Do segundo aparelho em diante o convite sai do próprio app, em **Ajustes → Aparelhos**, sem precisar entrar na VM.

## A chave da DeepSeek

Ela entra **uma vez**, direto na VM, e vira credencial cifrada presa àquela máquina. Nunca existe em variável de ambiente nem em arquivo em claro:

```bash
sudo systemd-ask-password "chave da DeepSeek:" | \
  sudo systemd-creds encrypt --name=cajui-deepseek-key - \
  /etc/cajui/cajui-deepseek-key.cred
sudo systemctl restart cajui-server
```

Sem ela o servidor sobe do mesmo jeito: classifica só pelas regras locais, e o assistente diz que está fora do ar. **Nada quebra por falta de IA** — essa é a regra RN-752.

## Está de pé?

```bash
curl -fsS https://cajui-finance.duckdns.org/health     # {"status":"ok"}
sudo systemctl status cajui-server
sudo journalctl -u cajui-server -n 50 --no-pager
```

O `/health` não é autenticado e **não conta nada** da casa: nem versão, nem se a IA está ligada, nem quantos lançamentos existem.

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

O registro de eventos já nasce cifrado (ADR-005). O backup copia o arquivo como está para o Object Storage, no bucket privado `cajui-backup`:

```bash
sudo tar -czf - -C /var/lib cajui | \
  oci os object put -bn cajui-backup --name "cajui-$(date +%F).tar.gz" --file -
```

Restaurar é o caminho inverso, com o serviço parado. **Restauração que nunca foi ensaiada não é backup** — o ensaio faz parte do critério de saída da Fase 7.

## O que já está no ar (22/09/2026)

O servidor **está de pé** em `https://cajui-finance.duckdns.org`, com certificado do Let's Encrypt emitido e renovação automática pelo Caddy. `GET /health` responde `{"status":"ok"}`. A chave da DeepSeek está cifrada na máquina e o assistente **responde de verdade**: cadastro, desafio assinado, sessão e pergunta foram exercitados ponta a ponta contra a produção, e os aparelhos de teste foram revogados em seguida.

Três coisas mordidas no caminho, que valem para a próxima vez:

- **A credencial da IA não pode ser obrigatória na unidade.** Credencial declarada e ausente faz o systemd recusar a subir o serviço inteiro (`status=243/CREDENTIALS`). Ela entra por um complemento em `cajui-server.service.d/10-ia.conf`, que o `deploy.sh` põe **só quando o arquivo existe**.
- **A ordem das regras do `iptables` importa.** As regras de 80 e 443 estavam **depois** do `REJECT` final da cadeia `INPUT`, então nunca eram alcançadas — e o Let's Encrypt não conseguia validar o domínio. Foram movidas para antes do `REJECT` e salvas com `netfilter-persistent save`.
- **Servidor no ar não quer dizer servidor atualizado.** O `/health` responde igual em qualquer versão — de propósito, para não contar nada a quem pergunta de fora. A consequência é que só um teste de rota real revela binário velho. Daí o `servidor-atualizar.ps1`, que tira a escolha do binário das mãos de quem está com pressa.

## O que ainda falta (Fase 7)

- Ensaiar a restauração do backup.
- O backup automático, diário, por `systemd.timer`.
- A web de consulta na Vercel, apontando para este mesmo endereço.
- A VM pede reinício desde a última leva de atualizações (`*** System restart required ***`). Fora do horário de uso: `sudo reboot`, e o serviço volta sozinho.
