#!/usr/bin/env bash
# Põe o Cajui de pé na VM, e pode rodar quantas vezes quiser.
#
# É idempotente de propósito: deploy que só funciona na primeira vez é
# deploy que ninguém confia em rodar quando o serviço está fora do ar. Rode
# duas vezes seguidas — a segunda não deve mudar nada.
#
# Uso, **na VM**:
#   sudo ./deploy.sh /caminho/para/cajui-server
#
# O binário vem da conferência do GitHub (artefato `cajui-server-linux-x64`,
# compilado em Ubuntu x86_64, a mesma arquitetura desta VM). Não há Dart aqui,
# e não precisa haver.
set -euo pipefail

BINARIO="${1:-}"
DOMINIO="${CAJUI_DOMAIN:-cajui-finance.duckdns.org}"
RAIZ=/opt/cajui
ETC=/etc/cajui

if [[ $EUID -ne 0 ]]; then
	echo "Rode com sudo: ele instala serviço e mexe em /etc." >&2
	exit 1
fi
if [[ -z "$BINARIO" || ! -f "$BINARIO" ]]; then
	echo "Uso: sudo ./deploy.sh /caminho/para/cajui-server" >&2
	exit 1
fi

passo() { echo; echo "== $*"; }

passo "usuário de serviço"
# Sem shell e sem casa: se alguém entrar por aqui, não tem para onde ir.
id -u cajui >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin cajui

passo "pastas"
install -d -o root -g root -m 0755 "$RAIZ"
install -d -o root -g root -m 0750 "$ETC"
install -d -o cajui -g cajui -m 0700 /var/lib/cajui

passo "binário do servidor"
# Confere o cabeçalho ELF antes de instalar (ADR-003). São quatro bytes de
# leitura que evitam o dia perdido de subir a arquitetura errada — ou um
# arquivo que nem é executável, porque o download falhou pela metade.
magic=$(head -c 4 "$BINARIO" | od -An -tx1 | tr -d ' \n')
if [[ "$magic" != "7f454c46" ]]; then
	echo "isto não é um executável ELF: $BINARIO" >&2
	exit 1
fi
arquitetura=$(od -An -tu1 -j 18 -N 1 "$BINARIO" | tr -d ' \n')
if [[ "$arquitetura" != "62" ]]; then
	echo "o binário não é x86-64 (e_machine=$arquitetura); esta VM é" >&2
	exit 1
fi
install -o root -g root -m 0755 "$BINARIO" "$RAIZ/cajui-server"

passo "chave que cifra os dados"
# Ela nasce aqui, na própria máquina, e **nunca existe fora dela**: nem no
# repositório, nem no PC de ninguém. Se esta chave se perder, o registro de
# eventos vira ruído — é o backup que salva, e ele sai já cifrado com ela.
if [[ -n "${CAJUI_DATA_KEY_FILE:-}" && -f "$ETC/cajui-data-key.cred" ]]; then
	# Ignorar calado seria o pior: a máquina ficaria com uma chave, os
	# backups com outra, e o dono achando que restaurou.
	echo "esta máquina JÁ TEM uma chave de dados: a do arquivo não foi usada." >&2
	echo "Restaurar exige máquina sem chave; veja o runbook, Se a VM sumir." >&2
	exit 1
fi
if [[ -n "${CAJUI_DATA_KEY_FILE:-}" ]]; then
	# Restauração numa máquina nova: a chave que o dono guardou entra por
	# arquivo. Conferida antes de valer — arquivo errado, vazio ou salvo
	# pelo Windows em outro formato não pode virar uma credencial que
	# depois impede o conserto.
	chave=$(tr -d '[:space:]\357\273\277' <"$CAJUI_DATA_KEY_FILE")
	if [[ ! "$chave" =~ ^[A-Za-z0-9+/]{43}=$ ]]; then
		echo "o arquivo não traz uma chave de dados: são 44 caracteres." >&2
		exit 1
	fi
	printf '%s' "$chave" |
		systemd-creds encrypt --name=cajui-data-key - "$ETC/cajui-data-key.novo"
	unset chave
	chmod 600 "$ETC/cajui-data-key.novo"
	mv "$ETC/cajui-data-key.novo" "$ETC/cajui-data-key.cred"
	echo "chave de dados restaurada do arquivo informado"
elif [[ ! -f "$ETC/cajui-data-key.cred" ]]; then
	dart_key=$(head -c 32 /dev/urandom | base64 -w0)
	printf '%s' "$dart_key" |
		systemd-creds encrypt --name=cajui-data-key - "$ETC/cajui-data-key.cred"
	unset dart_key
	chmod 600 "$ETC/cajui-data-key.cred"
	echo "chave de dados criada e cifrada nesta máquina"
	echo "ATENÇÃO: guarde uma cópia dela fora daqui (runbook, A chave dos dados)"
else
	echo "chave de dados já existe"
fi

passo "credencial da IA"
if [[ ! -f "$ETC/cajui-deepseek-key.cred" ]]; then
	cat >&2 <<-'AVISO'
		A chave da DeepSeek ainda não está cifrada nesta máquina.
		Rode UMA VEZ, e cole a chave quando ele pedir (ela não vai para
		o histórico do shell nem para arquivo em claro):

		  sudo systemd-ask-password "chave da DeepSeek:" | \
		    sudo systemd-creds encrypt --name=cajui-deepseek-key - \
		    /etc/cajui/cajui-deepseek-key.cred

		Sem ela o servidor sobe do mesmo jeito, classificando só pelas
		regras locais — e o assistente diz que está fora do ar.
	AVISO
fi

passo "chave da casa"
# A chave que todos os aparelhos do dono apresentam (ADR-020). Nasce no PC
# dele e chega aqui por arquivo, uma vez; fica cifrada e presa a esta
# máquina, como a chave dos dados. Sem ela o servidor sobe e só aceita a
# autenticação antiga, por aparelho cadastrado.
if [[ -n "${CAJUI_ACCESS_KEY_FILE:-}" ]]; then
	chave=$(tr -d '[:space:]\357\273\277' <"$CAJUI_ACCESS_KEY_FILE")
	if [[ ${#chave} -lt 16 ]]; then
		echo "a chave da casa precisa ter ao menos 16 caracteres." >&2
		exit 1
	fi
	printf '%s' "$chave" |
		systemd-creds encrypt --name=cajui-access-key - "$ETC/cajui-access-key.novo"
	unset chave
	chmod 600 "$ETC/cajui-access-key.novo"
	mv "$ETC/cajui-access-key.novo" "$ETC/cajui-access-key.cred"
	shred -u "$CAJUI_ACCESS_KEY_FILE"
	echo "chave da casa cifrada nesta máquina; o arquivo em claro foi destruído"
elif [[ ! -f "$ETC/cajui-access-key.cred" ]]; then
	cat >&2 <<-'AVISO'
		A chave da casa ainda não está nesta máquina. No PC, com a chave
		em Documentos\Cajui\chave\cajui-chave-da-casa.txt, rode
		  .\scripts\servidor-atualizar.ps1 -ChaveDaCasa
		Sem ela só os aparelhos cadastrados do jeito antigo entram.
	AVISO
fi

passo "código do autenticador"
# O segredo do código de seis dígitos da web (ADR-027). Nasce no PC do
# dono, chega aqui por arquivo e fica cifrado e preso a esta máquina, como
# a chave da casa. Sem ele, a web entra só com a chave longa.
if [[ -n "${CAJUI_TOTP_FILE:-}" ]]; then
	segredo=$(tr -d '[:space:]\357\273\277' <"$CAJUI_TOTP_FILE")
	if [[ ${#segredo} -lt 16 ]]; then
		echo "o segredo do autenticador precisa ter ao menos 16 caracteres." >&2
		exit 1
	fi
	printf '%s' "$segredo" |
		systemd-creds encrypt --name=cajui-totp - "$ETC/cajui-totp.novo"
	unset segredo
	chmod 600 "$ETC/cajui-totp.novo"
	mv "$ETC/cajui-totp.novo" "$ETC/cajui-totp.cred"
	shred -u "$CAJUI_TOTP_FILE"
	echo "segredo do autenticador cifrado nesta máquina; o arquivo em claro foi destruído"
fi

passo "IA do Claude"
# O dono usou o Claude por um dia (18/10/2026) e volta à DeepSeek depois.
# Com a credencial do Claude, o servidor fala com ele; sem ela, com a
# DeepSeek, que nunca sai daqui. A chave chega por arquivo, fica cifrada e
# presa a esta máquina, e o arquivo em claro é destruído.
if [[ -n "${CAJUI_CLAUDE_FILE:-}" ]]; then
	chave=$(tr -d '[:space:]\357\273\277' <"$CAJUI_CLAUDE_FILE")
	if [[ ${#chave} -lt 20 ]]; then
		echo "a chave do Claude parece curta demais: confira o arquivo." >&2
		exit 1
	fi
	printf '%s' "$chave" |
		systemd-creds encrypt --name=cajui-claude-key - "$ETC/cajui-claude-key.novo"
	unset chave
	chmod 600 "$ETC/cajui-claude-key.novo"
	mv "$ETC/cajui-claude-key.novo" "$ETC/cajui-claude-key.cred"
	shred -u "$CAJUI_CLAUDE_FILE"
	echo "chave do Claude cifrada nesta máquina; o arquivo em claro foi destruído"
fi
if [[ "${CAJUI_CLAUDE_OFF:-}" == "1" ]]; then
	rm -f "$ETC/cajui-claude-key.cred"
	echo "credencial do Claude removida: o servidor volta à DeepSeek"
fi

passo "serviço"
install -m 0644 "$(dirname "$0")/../deploy/cajui-server.service" \
	/etc/systemd/system/cajui-server.service
# A credencial da IA só é exigida quando existe: obrigatória e ausente, o
# systemd nem deixa o serviço subir — e faltar a chave da IA não pode
# derrubar o app (RN-752).
COMPLEMENTO=/etc/systemd/system/cajui-server.service.d
if [[ -f "$ETC/cajui-deepseek-key.cred" ]]; then
	install -d -m 0755 "$COMPLEMENTO"
	cat >"$COMPLEMENTO/10-ia.conf" <<-'UNIDADE'
		[Service]
		LoadCredentialEncrypted=cajui-deepseek-key:/etc/cajui/cajui-deepseek-key.cred
	UNIDADE
else
	rm -f "$COMPLEMENTO/10-ia.conf"
fi
if [[ -f "$ETC/cajui-claude-key.cred" ]]; then
	install -d -m 0755 "$COMPLEMENTO"
	cat >"$COMPLEMENTO/15-claude.conf" <<-'UNIDADE'
		[Service]
		LoadCredentialEncrypted=cajui-claude-key:/etc/cajui/cajui-claude-key.cred
	UNIDADE
else
	rm -f "$COMPLEMENTO/15-claude.conf"
fi
if [[ -f "$ETC/cajui-access-key.cred" ]]; then
	install -d -m 0755 "$COMPLEMENTO"
	cat >"$COMPLEMENTO/20-casa.conf" <<-'UNIDADE'
		[Service]
		LoadCredentialEncrypted=cajui-access-key:/etc/cajui/cajui-access-key.cred
	UNIDADE
else
	rm -f "$COMPLEMENTO/20-casa.conf"
fi
if [[ -f "$ETC/cajui-totp.cred" ]]; then
	install -d -m 0755 "$COMPLEMENTO"
	cat >"$COMPLEMENTO/30-codigo.conf" <<-'UNIDADE'
		[Service]
		LoadCredentialEncrypted=cajui-totp:/etc/cajui/cajui-totp.cred
	UNIDADE
else
	rm -f "$COMPLEMENTO/30-codigo.conf"
fi
systemctl daemon-reload
systemctl enable cajui-server
systemctl restart cajui-server

passo "backup diário"
# Vai aqui para o backup nunca ficar para trás do resto: script e unidades
# sobem junto com o servidor, e a VM refeita do zero já nasce com eles.
install -m 0755 "$(dirname "$0")/cajui-backup.sh" /usr/local/bin/cajui-backup.sh
install -m 0644 "$(dirname "$0")/../deploy/cajui-backup.service" \
	/etc/systemd/system/cajui-backup.service
install -m 0644 "$(dirname "$0")/../deploy/cajui-backup.timer" \
	/etc/systemd/system/cajui-backup.timer
systemctl daemon-reload
systemctl enable --now cajui-backup.timer

passo "vigia do servidor"
# Religa o servidor que está de pé mas parou de responder.
install -m 0755 "$(dirname "$0")/cajui-watch.sh" /usr/local/bin/cajui-watch.sh
install -m 0644 "$(dirname "$0")/../deploy/cajui-watch.service" \
	/etc/systemd/system/cajui-watch.service
install -m 0644 "$(dirname "$0")/../deploy/cajui-watch.timer" \
	/etc/systemd/system/cajui-watch.timer
systemctl daemon-reload
systemctl enable --now cajui-watch.timer

passo "Caddy, para o TLS"
if ! command -v caddy >/dev/null 2>&1; then
	apt-get update -qq
	apt-get install -y -qq debian-keyring debian-archive-keyring apt-transport-https curl
	curl -1sLf https://dl.cloudsmith.io/public/caddy/stable/gpg.key |
		gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
	curl -1sLf https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt |
		tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
	apt-get update -qq
	apt-get install -y -qq caddy
fi
# O arquivo é conferido **antes** de entrar no lugar do que está
# funcionando. Sem isto, um Caddyfile com erro falhava no `reload`, caía
# no `restart`, e o `restart` derrubava o HTTPS sem conseguir subir de
# novo. O `sshd`, logo abaixo, já fazia assim.
if caddy validate --adapter caddyfile \
	--config "$(dirname "$0")/../deploy/Caddyfile" >/dev/null 2>&1; then
	install -m 0644 "$(dirname "$0")/../deploy/Caddyfile" /etc/caddy/Caddyfile
	sed -i "s/cajui-finance\.duckdns\.org/$DOMINIO/" /etc/caddy/Caddyfile
	systemctl reload caddy || systemctl restart caddy
else
	echo "atenção: o Caddyfile novo não passa na conferência; o antigo continua valendo" >&2
fi

passo "SSH por dentro do HTTPS (túnel na 443)"
# Rede de escola, trabalho ou hotel costuma fechar a porta 22 e deixar passar
# só a 443. O Caddy entrega, por um caminho secreto, as conexões ao wstunnel,
# que as leva ao `sshd` local — a chave de SSH continua obrigatória. Não é
# sslh: ele ocuparia a 443 e o Caddy deixaria de ver o IP real de quem chega.
# O segredo nasce no PC do dono (scripts/ssh-443.ps1) e entra por arquivo,
# como as outras chaves; não está no repositório nem no `ps`.
WSTUNNEL_VERSAO=11.1.0
WSTUNNEL_SHA256=512edf4e7bb64fc133522220123514868fae75b5bae4124b53e396787276aa23
novo_segredo=0
if [[ -n "${CAJUI_SSH_TUNNEL_FILE:-}" ]]; then
	segredo=$(LC_ALL=C tr -d '[:space:]\357\273\277' <"$CAJUI_SSH_TUNNEL_FILE")
	# Só hexadecimal: o valor entra num arquivo do Caddy, e nada que não seja
	# letra e número pode passar por ali.
	if [[ ! "$segredo" =~ ^[0-9a-f]{32,}$ ]]; then
		echo "o segredo do túnel precisa ter 32 ou mais caracteres hexadecimais" >&2
		exit 1
	fi
	(umask 077 && printf 'WSTUNNEL_RESTRICT_HTTP_UPGRADE_PATH_PREFIX=%s\n' "$segredo" \
		>"$ETC/ssh-tunnel.env")
	install -d -m 0755 /etc/caddy
	getent group caddy >/dev/null || groupadd --system caddy
	install -m 0640 -o root -g caddy /dev/null /etc/caddy/cajui-ssh-tunnel.conf
	# `log_skip`: o caminho secreto não vai para o registro de acessos.
	printf 'handle /%s/* {\n\tlog_skip\n\treverse_proxy 127.0.0.1:8081\n}\n' "$segredo" \
		>/etc/caddy/cajui-ssh-tunnel.conf
	novo_segredo=1
fi
if [[ -f "$ETC/ssh-tunnel.env" ]]; then
	if ! /usr/local/bin/wstunnel --version 2>/dev/null | grep -q "$WSTUNNEL_VERSAO"; then
		tmp=$(mktemp -d)
		curl -fsSL -o "$tmp/wstunnel.tgz" \
			"https://github.com/erebe/wstunnel/releases/download/v${WSTUNNEL_VERSAO}/wstunnel_${WSTUNNEL_VERSAO}_linux_amd64.tar.gz"
		echo "$WSTUNNEL_SHA256  $tmp/wstunnel.tgz" | sha256sum -c --quiet - || {
			echo "o wstunnel baixado não confere com o hash esperado" >&2
			exit 1
		}
		tar -xzf "$tmp/wstunnel.tgz" -C "$tmp" wstunnel
		install -m 0755 "$tmp/wstunnel" /usr/local/bin/wstunnel
		rm -rf "$tmp"
	fi
	install -m 0644 "$(dirname "$0")/../deploy/cajui-ssh-tunnel.service" \
		/etc/systemd/system/cajui-ssh-tunnel.service
	systemctl daemon-reload
	systemctl enable cajui-ssh-tunnel >/dev/null 2>&1
	if [[ "$novo_segredo" == 1 ]]; then
		systemctl restart cajui-ssh-tunnel
	else
		systemctl start cajui-ssh-tunnel
	fi
	# Mesma cautela do Caddy lá em cima: conferir antes de recarregar, e se o
	# trecho do túnel for recusado, ele sai e o HTTPS segue como estava.
	# O `grep` pega o caso de o Caddyfile novo ter sido recusado lá em cima:
	# o antigo não importa o trecho, e dizer "pronto" seria mentira.
	if grep -q cajui-ssh-tunnel /etc/caddy/Caddyfile &&
		caddy validate --adapter caddyfile --config /etc/caddy/Caddyfile >/dev/null 2>&1; then
		systemctl reload caddy || systemctl restart caddy
		echo "ok  túnel de SSH pronto na 443"
	else
		rm -f /etc/caddy/cajui-ssh-tunnel.conf
		echo "atenção: o Caddy recusou o trecho do túnel; nada foi trocado" >&2
	fi
else
	echo "sem túnel: rode .\\scripts\\ssh-443.ps1 e depois servidor-atualizar.ps1 -SshPorHttps"
fi
if [[ -n "${CAJUI_SSH_TUNNEL_FILE:-}" && -f "${CAJUI_SSH_TUNNEL_FILE}" ]]; then
	shred -u "$CAJUI_SSH_TUNNEL_FILE"
fi

passo "SSH que aguenta a varredura da porta 22"
# Vai aqui, e não só na máquina, para uma VM refeita do zero nascer com o
# conserto. Nunca se recarrega o `sshd` com configuração inválida: `sshd -t`
# primeiro, e `reload` em vez de `restart`, que mantém as sessões abertas.
install -m 0644 "$(dirname "$0")/../deploy/sshd-varredura.conf" \
	/etc/ssh/sshd_config.d/99-cajui-varredura.conf
if sshd -t; then
	systemctl reload ssh
	echo "ok  sshd recarregado"
else
	rm -f /etc/ssh/sshd_config.d/99-cajui-varredura.conf
	echo "atenção: configuração de sshd recusada; nada foi trocado" >&2
fi

passo "conferindo"
sleep 2
systemctl is-active --quiet cajui-server && echo "ok  serviço de pé" || {
	echo "o serviço não subiu:" >&2
	journalctl -u cajui-server -n 20 --no-pager >&2
	exit 1
}
curl -fsS --max-time 10 http://127.0.0.1:8080/health >/dev/null &&
	echo "ok  responde por dentro" ||
	echo "atenção: /health não respondeu por dentro"
curl -fsS --max-time 20 "https://$DOMINIO/health" >/dev/null &&
	echo "ok  responde pela internet, com TLS" ||
	echo "atenção: ainda não responde por fora (o certificado pode estar sendo emitido)"

# A chave em claro só some depois de o serviço subir com ela: destruída
# antes, um tropeço no meio deixaria a máquina sem chave e o dono sem
# arquivo.
if [[ -n "${CAJUI_DATA_KEY_FILE:-}" && -f "${CAJUI_DATA_KEY_FILE}" ]]; then
	shred -u "$CAJUI_DATA_KEY_FILE"
	echo "ok  o arquivo com a chave em claro foi destruído"
fi

echo
echo "Pronto. Rodar de novo não muda nada."
