#!/usr/bin/env bash
# O backup diário do registro de eventos. Chamado pelo `cajui-backup.timer`.
#
# O registro **já nasce cifrado** (ADR-005), então aqui se copia o arquivo
# como está — e **a chave não vai junto**. Backup com a chave ao lado é
# backup que não protege de quem leva os dois. A cópia da chave fica com o
# dono, fora da máquina (runbook, "A chave dos dados").
#
# A cópia sai da máquina por dois caminhos, e nenhum deles custa:
#
#   1. o computador do dono **vem buscar** (`scripts/backup-baixar.ps1`), com
#      a chave de SSH que ele já tem — nada a configurar aqui;
#   2. o balde do Object Storage, por um **endereço de escrita** guardado em
#      `/etc/cajui/backup-url`. Quem tem o endereço só consegue gravar: não
#      lê, não lista, não apaga. Sem o arquivo, este caminho fica desligado.
#
# O endereço é segredo, e por isso **nunca aparece no diário**: nem no
# sucesso, nem na falha.
set -euo pipefail

DADOS=/var/lib/cajui
DESTINO=/var/backups/cajui
ENDERECO=/etc/cajui/backup-url
GUARDAR_DIAS=30

mkdir -p "$DESTINO"
nome="cajui-$(date +%F).tar.gz"

# Grava num temporário e só então dá o nome de verdade: quem vem buscar
# nunca encontra um arquivo pela metade, e uma segunda cópia no mesmo
# dia que falhe não estraga a primeira.
#
# O `tar` sai com 1 quando um arquivo muda enquanto é lido — o servidor
# gravou um fato naquele instante. Não é erro: o registro só cresce, a
# cópia leva um começo inteiro dele, e a leitura tolera a última linha
# incompleta. Qualquer outro código é falha de verdade.
tar -czf "$DESTINO/.$nome.tmp" -C "$(dirname "$DADOS")" "$(basename "$DADOS")" ||
	[[ $? -eq 1 ]]
mv "$DESTINO/.$nome.tmp" "$DESTINO/$nome"
# O computador do dono busca como `ubuntu`: a cópia é legível, e não faz mal
# — o conteúdo é o registro cifrado, e a chave não está aqui.
chmod 0644 "$DESTINO/$nome"
echo "backup local: $DESTINO/$nome ($(du -h "$DESTINO/$nome" | cut -f1))"

falhou=0
if [[ -r "$ENDERECO" ]]; then
	url=$(tr -d '[:space:]' <"$ENDERECO")
	# `--fail` faz a recusa do servidor virar erro; `--silent --show-error`
	# diz o motivo sem repetir o endereço; `--globoff` impede que um `[`
	# ou `{` no endereço vire erro de sintaxe — que o imprimiria inteiro.
	if curl --fail --silent --show-error --globoff --max-time 120 \
		-X PUT --data-binary "@$DESTINO/$nome" "${url%/}/$nome" >/dev/null; then
		echo "enviado para o balde"
	else
		echo "o envio ao balde FALHOU; o backup local foi feito" >&2
		falhou=1
	fi
	unset url
else
	echo "sem endereço do balde: só o backup local foi feito"
fi

# Mantém um mês. Sem isto, o disco enche sozinho num ano.
find "$DESTINO" -name 'cajui-*.tar.gz' -mtime +"$GUARDAR_DIAS" -delete

# Endereço configurado e envio recusado é falha da unidade, e não aviso:
# todo endereço de escrita tem validade, e vencido o backup de fora
# pararia sem ninguém ver — `systemctl status` diria que deu certo.
exit "$falhou"
