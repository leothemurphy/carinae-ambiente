#!/bin/bash
# CarinaeOS (03/12) — copiar o Windows do SSD para o HD WDC de 500 GB (o do Fedora, que é APAGADO).
# Corre no CarinaeOS, com o Windows desligado. Não mexe no SSD (só lê o Windows de lá).
#  1) confirma que o disco é mesmo o WDC WD5000AAKX de 500 GB e que nada dele está a ser usado;
#  2) pede para escrever APAGAR FEDORA;
#  3) apaga o HD e cria as partições do Windows: arranque (300 MB), reservada (16 MB), C: (o resto) e
#     recuperação (1 GB);
#  4) copia o C: e a recuperação do SSD (só o espaço ocupado, ~110 GB: uns 20 a 30 minutos) e alarga o
#     C: copiado para ocupar o HD todo.
# O arranque do Windows novo prepara-se depois, no Windows antigo (o comando bcdboot que o Claude dá).
#   bash ~/carinaeos-correcoes/windows-hd/copiar-windows.sh
set -euo pipefail
REG=~/carinaeos-correcoes/windows-hd/copia.log
exec > >(tee -a "$REG") 2>&1
echo "== $(date '+%d/%m %H:%M') copiar o Windows para o HD WDC"
sudo -v

# ---- os discos, pelo modelo (as letras sda/sdb/sdc podem mudar de um arranque para o outro) ----
id_alvo=$(ls /dev/disk/by-id/ata-WDC_WD5000AAKX* 2>/dev/null | grep -v -- '-part' | head -1 || true)
id_ssd=$(ls /dev/disk/by-id/ata-SanDisk_SD8SB8U* 2>/dev/null | grep -v -- '-part' | head -1 || true)
[ -n "$id_alvo" ] || { echo "PARO: não encontrei o HD WDC WD5000AAKX."; exit 1; }
[ -n "$id_ssd" ] || { echo "PARO: não encontrei o SSD SanDisk."; exit 1; }
ALVO=$(readlink -f "$id_alvo"); SSD=$(readlink -f "$id_ssd")
[ "$ALVO" != "$SSD" ] || { echo "PARO: o alvo e o SSD são o mesmo disco?!"; exit 1; }
p() { case "$1" in *[0-9]) echo "${1}p$2";; *) echo "$1$2";; esac; }
C_ORIG=$(p "$SSD" 2); R_ORIG=$(p "$SSD" 4)
echo "alvo (vai ser apagado): $ALVO  $(lsblk -dno MODEL,SIZE "$ALVO")"
echo "SSD (só se lê):         $SSD  $(lsblk -dno MODEL,SIZE "$SSD")"

# ---- verificações ----
[ "$(sudo blockdev --getsize64 "$ALVO")" = 500107862016 ] || { echo "PARO: o alvo não tem o tamanho esperado (500 GB)."; exit 1; }
if lsblk -nro MOUNTPOINTS "$ALVO" | grep -q .; then echo "PARO: há partições do HD WDC montadas:"; lsblk "$ALVO"; exit 1; fi
if findmnt -no SOURCE / | grep -q "^$ALVO"; then echo "PARO: o sistema está a correr deste disco!"; exit 1; fi
[ "$(lsblk -no FSTYPE "$C_ORIG")" = ntfs ] || { echo "PARO: $C_ORIG não é o Windows (NTFS)."; exit 1; }
[ "$(lsblk -no PARTTYPE "$R_ORIG")" = de94bba4-06d1-4d40-a16a-bfd50179d6ac ] || { echo "PARO: $R_ORIG não é a recuperação do Windows."; exit 1; }
if lsblk -nro MOUNTPOINTS "$C_ORIG" "$R_ORIG" | grep -q .; then echo "PARO: o Windows do SSD está montado: desmonte-o primeiro."; exit 1; fi
if ! sudo ntfs-3g.probe --readonly "$C_ORIG"; then
    echo "PARO: o Windows não foi desligado por completo (Arranque rápido/hibernação). Veja a etapa 1."; exit 1
fi
for f in sfdisk wipefs mkfs.vfat ntfsclone ntfsresize; do command -v $f >/dev/null || { echo "PARO: falta o programa $f."; exit 1; }; done
echo; lsblk -o NAME,SIZE,FSTYPE,LABEL "$ALVO"; echo
echo "TUDO o que está no HD acima (o Fedora) vai ser APAGADO para sempre."
read -r -p "Para continuar, escreva APAGAR FEDORA: " resp
[ "$resp" = "APAGAR FEDORA" ] || { echo "Não escreveu APAGAR FEDORA: não mexi em nada."; exit 1; }

# ---- partições novas ----
echo "== a apagar o HD e a criar as partições"
sudo wipefs -a "$ALVO"?* 2>/dev/null || true
sudo wipefs -a "$ALVO"
TOT=$(( $(sudo blockdev --getsize64 "$ALVO") / 1048576 ))
C_MIB=$(( TOT - 1 - 300 - 16 - 1024 - 4 ))
sudo sfdisk --wipe always "$ALVO" <<EOF
label: gpt
size=300MiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name="EFI system partition"
size=16MiB, type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE, name="Microsoft reserved partition"
size=${C_MIB}MiB, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"
size=1024MiB, type=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC, name="Recovery", attrs="RequiredPartition GUID:63"
EOF
sudo partprobe "$ALVO" 2>/dev/null || true; sudo udevadm settle; sleep 2
E1=$(p "$ALVO" 1); C=$(p "$ALVO" 3); R=$(p "$ALVO" 4)
sudo mkfs.vfat -F 32 -n SYSTEM "$E1" >/dev/null
echo "== a copiar o C: (só o espaço ocupado; demora — não desligue o PC)"
sudo ntfsclone --overwrite "$C" "$C_ORIG"
echo "== a copiar a recuperação"
sudo ntfsclone --overwrite "$R" "$R_ORIG"
echo "== a alargar o C: copiado ao HD todo"
yes | sudo ntfsresize --force "$C" >/dev/null
echo "== a verificar"
sudo ntfs-3g.probe --readonly "$C" && echo "C: copiado — bem" || echo "C: copiado — o Windows vai verificar o disco no 1.º arranque (normal depois de alargar)"
echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTLABEL "$ALVO"
echo "== feito $(date '+%H:%M'). O Windows antigo no SSD está igual. Próximo passo: o arranque (etapa 3)."
