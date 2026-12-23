#!/usr/bin/env bash
# Vigia do servidor: pergunta se ele está vivo e, depois de três silêncios
# seguidos, reinicia o serviço.
#
# O systemd já religa o processo que cai (`Restart=on-failure`). Este script
# cobre o outro caso: o processo de pé que parou de responder. Uma falha só
# não basta, porque um reinício do próprio deploy também deixa a porta muda
# por alguns segundos.
set -euo pipefail

ENDERECO="${CAJUI_HEALTH_URL:-http://127.0.0.1:8080/health}"
CONTADOR="${CAJUI_WATCH_FILE:-/run/cajui-watch/falhas}"
SERVICO="${CAJUI_WATCH_SERVICE:-cajui-server}"
LIMITE=3

mkdir -p "$(dirname "$CONTADOR")"

if curl --fail --silent --max-time 10 --output /dev/null "$ENDERECO"; then
	rm -f "$CONTADOR"
	exit 0
fi

falhas=$(($(cat "$CONTADOR" 2>/dev/null || echo 0) + 1))
echo "$falhas" >"$CONTADOR"
echo "sem resposta em $ENDERECO ($falhas de $LIMITE)"

if ((falhas >= LIMITE)); then
	rm -f "$CONTADOR"
	echo "reiniciando $SERVICO"
	systemctl restart "$SERVICO"
fi
