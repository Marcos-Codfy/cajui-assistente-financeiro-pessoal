#!/usr/bin/env bash
# Ensaia o backup e a restauração, **sem tocar nos dados de verdade**.
#
# Restauração que nunca foi ensaiada não é backup: é esperança. Este script
# faz o caminho inteiro numa pasta temporária, confere a cadeia de hash dos
# dois lados e apaga o que criou.
#
# Uso, na VM:  sudo ./ensaio-backup.sh
set -euo pipefail

DADOS=/var/lib/cajui
CRED=/etc/cajui/cajui-data-key.cred
ENSAIO=$(mktemp -d)
trap 'rm -rf "$ENSAIO"' EXIT

if [[ $EUID -ne 0 ]]; then
	echo "Rode com sudo: ele lê a credencial do serviço." >&2
	exit 1
fi

passo() { echo; echo "== $*"; }

# O `dbtool` recebe a credencial do mesmo jeito que o serviço (ADR-005), o
# que exige sudo e deixa rastro no diário do sistema.
db() {
	systemd-run --pipe --quiet \
		--property=LoadCredentialEncrypted=cajui-data-key:"$CRED" \
		/opt/cajui/cajui-server db "$@"
}

passo "1. o registro de hoje confere?"
db verify "$DADOS"

passo "2. backup"
tar -czf "$ENSAIO/backup.tar.gz" -C /var/lib cajui
echo "$(du -h "$ENSAIO/backup.tar.gz" | cut -f1) gerado"

passo "3. restauração, numa pasta separada"
mkdir -p "$ENSAIO/restaurado"
tar -xzf "$ENSAIO/backup.tar.gz" -C "$ENSAIO/restaurado"
chown -R cajui:cajui "$ENSAIO/restaurado/cajui"

passo "4. o restaurado confere?"
db verify "$ENSAIO/restaurado/cajui"

passo "5. é byte a byte o mesmo?"
if diff -r "$DADOS" "$ENSAIO/restaurado/cajui" >/dev/null; then
	echo "ok  idêntico ao original"
else
	# Diferença aqui não é necessariamente falha: o serviço pode ter
	# gravado um evento entre o backup e a comparação. O que **não** pode
	# é o passo 4 falhar.
	echo "atenção: há diferença — confira se o serviço gravou no meio do ensaio"
	diff -rq "$DADOS" "$ENSAIO/restaurado/cajui" || true
fi

passo "pronto"
echo "O ensaio não tocou em $DADOS. A pasta temporária já foi apagada."
