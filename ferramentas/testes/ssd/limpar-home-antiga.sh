#!/bin/bash
# CarinaeOS (03/12) — depois de reiniciar: confirma que a pasta pessoal já vem da partição nova
# ("CarinaeOS-Casa") e só então apaga a cópia antiga, que ficou escondida por baixo no disco do sistema.
#   bash ~/carinaeos-correcoes/ssd/limpar-home-antiga.sh
set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"
REG=~/carinaeos-correcoes/ssd/libertar.log
exec > >(tee -a "$REG") 2>&1
echo "== $(date '+%d/%m %H:%M') apagar a pasta pessoal antiga"
sudo -v
SRC=$(findmnt -no SOURCE /home || true)
[ -n "$SRC" ] && [ "$(lsblk -no LABEL "$SRC")" = CarinaeOS-Casa ] || { echo "PARO: o /home não está na partição nova (está: ${SRC:-no disco do sistema}). Não apaguei nada."; exit 1; }
R=$(mktemp -d)
sudo mount --bind / "$R"
[ "$(findmnt -no SOURCE "$R")" = "$(findmnt -no SOURCE /)" ] || { sudo umount "$R"; echo "PARO: algo estranho com o disco do sistema."; exit 1; }
VELHA=$(sudo du -sxb "$R/home" | cut -f1); NOVA=$(sudo du -sxb /home | cut -f1)
echo "   pasta pessoal na partição nova: $(( NOVA / 1073741824 )) GB · cópia antiga (escondida): $(( VELHA / 1073741824 )) GB"
if [ "$NOVA" -lt $(( VELHA * 9 / 10 )) ]; then
    sudo umount "$R"; echo "PARO: a partição nova tem bem menos do que a cópia antiga — não apaguei nada. Diga ao Claude."; exit 1
fi
[ -d "/home/$USER" ] && [ -e "/home/$USER/.config" ] || { sudo umount "$R"; echo "PARO: não vejo a sua pasta na partição nova."; exit 1; }
df -h / | tail -1
read -r -p "Apagar a cópia antiga ($(( VELHA / 1073741824 )) GB)? Escreva APAGAR HOME ANTIGA: " resp
[ "$resp" = "APAGAR HOME ANTIGA" ] || { sudo umount "$R"; echo "Não apaguei nada."; exit 1; }
sudo find "$R/home" -mindepth 1 -maxdepth 1 -xdev -exec rm -rf --one-file-system {} +
sudo umount "$R"; rmdir "$R"
echo "== feito. Espaço agora:"
df -h / /home
