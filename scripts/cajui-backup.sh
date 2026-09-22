#!/usr/bin/env bash
# O backup diário do registro de eventos. Chamado pelo `cajui-backup.timer`.
#
# O registro **já nasce cifrado** (ADR-005), então aqui se copia o arquivo
# como está — e **a chave não vai junto**. Backup com a chave ao lado é
# backup que não protege de quem leva os dois.
#
# Guarda as cópias localmente e manda para o Object Storage quando a CLI da
# Oracle estiver configurada. Sem ela, o backup local continua acontecendo:
# metade do backup é melhor que nenhum, e o erro fica no diário do sistema.
set -euo pipefail

DADOS=/var/lib/cajui
DESTINO=/var/backups/cajui
BALDE=cajui-backup
GUARDAR_DIAS=30

mkdir -p "$DESTINO"
nome="cajui-$(date +%F).tar.gz"

tar -czf "$DESTINO/$nome" -C "$(dirname "$DADOS")" "$(basename "$DADOS")"
echo "backup local: $DESTINO/$nome ($(du -h "$DESTINO/$nome" | cut -f1))"

# Cópia fora da máquina. Um backup que mora no mesmo disco que os dados não
# protege do que mais acontece: perder a máquina.
if command -v oci >/dev/null 2>&1; then
	oci os object put -bn "$BALDE" --name "$nome" --file "$DESTINO/$nome" --force
	echo "enviado para o balde $BALDE"
else
	echo "aviso: a CLI da Oracle não está instalada; só o backup local foi feito" >&2
fi

# Mantém um mês. Sem isto, o disco enche sozinho num ano.
find "$DESTINO" -name 'cajui-*.tar.gz' -mtime +"$GUARDAR_DIAS" -delete
