#!/bin/bash
# CarinaeOS (03/12) — partições novas para o "Juntar discos" (pedido do Leo):
#  A) HD WDC: o C: do Windows passa de 464 GB para 200 GB (ocupa ~110 GB); a recuperação fica no fim;
#     no meio nasce "DISCO WDC" (NTFS, ~264 GB).
#  B) HD Samsung: apaga o CarinaeOS 1.0 antigo (80 GB) e o arranque dele (512 MB), tira a entrada
#     "carinaeos" do menu do PC; no lugar nasce "DISCO SAMSUNG" (NTFS, ~80 GB).
#     O ARQUIVOS e o "Novo volume" NÃO são tocados.
# Depois: juntar as duas pela ferramenta "Juntar discos".
#   bash ~/carinaeos-correcoes/discos/dividir-discos.sh
set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"
mkdir -p ~/carinaeos-correcoes/discos
REG=~/carinaeos-correcoes/discos/dividir.log
exec > >(tee -a "$REG") 2>&1
echo "== $(date '+%d/%m %H:%M') dividir os discos"
sudo -v
falta=""
for f in sfdisk wipefs partx ntfsresize ntfs-3g.probe mkfs.ntfs efibootmgr blkid update-grub; do command -v $f >/dev/null || falta="$falta $f"; done
[ -z "$falta" ] || { echo "PARO: faltam programas:$falta"; exit 1; }
disco() { ls /dev/disk/by-id/ata-$1* 2>/dev/null | grep -v -- '-part' | head -1; }
W=$(readlink -f "$(disco WDC_WD5000AAKX)"); S=$(readlink -f "$(disco SAMSUNG_HD502HJ)")
[ -b "$W" ] && [ -b "$S" ] && [ "$W" != "$S" ] || { echo "PARO: não encontrei o HD WDC e o HD Samsung."; exit 1; }
inicio() { cat /sys/class/block/$(basename "$1")/start; }
tam() { cat /sys/class/block/$(basename "$1")/size; }
montada() { lsblk -nro MOUNTPOINTS "$1" | grep -q .; }
GIB=2097152                                   # setores (512 B) num GiB
TIPO_NTFS=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7

# ======== verificações (antes de mexer em qualquer coisa) ========
# --- WDC
[ "$(lsblk -no FSTYPE,LABEL "${W}3" | xargs)" = "ntfs Windows HD" ] || { echo "PARO: ${W}3 não é o Windows HD."; exit 1; }
[ "$(lsblk -no PARTTYPE "${W}4")" = de94bba4-06d1-4d40-a16a-bfd50179d6ac ] || { echo "PARO: ${W}4 não é a recuperação."; exit 1; }
[ ! -e "${W}5" ] || { echo "PARO: o WDC já tem uma 5.ª partição."; exit 1; }
for n in 1 2 3 4; do montada "${W}$n" && { echo "PARO: ${W}$n está montada."; exit 1; }; done
sudo ntfs-3g.probe --readonly "${W}3" || { echo "PARO: o Windows HD não foi desligado por completo (desligue-o com Shift+Encerrar, ou desligue o Arranque rápido)."; exit 1; }
USO=$(sudo ntfsresize --info --force "${W}3" | sed -n 's/^Space in use *: \([0-9]*\) MB.*/\1/p')
[ "${USO:-999999}" -lt 180000 ] || { echo "PARO: o Windows ocupa ${USO} MB — não cabe com folga em 200 GB."; exit 1; }
C_SET=$(( 200 * GIB ))                                            # 200 GiB
C_FIM=$(( $(inicio "${W}3") + C_SET ))
LIVRE_W=$(( $(inicio "${W}4") - C_FIM ))
[ $LIVRE_W -gt $(( 100 * GIB )) ] || { echo "PARO: as contas do WDC não batem certo."; exit 1; }
# --- Samsung
[ "$(lsblk -no FSTYPE,LABEL "${S}2" | xargs)" = "ntfs ARQUIVOS" ] || { echo "PARO: ${S}2 não é o ARQUIVOS."; exit 1; }
[ "$(lsblk -no FSTYPE,LABEL "${S}5" | xargs)" = "ntfs Novo volume" ] || { echo "PARO: ${S}5 não é o Novo volume."; exit 1; }
[ "$(lsblk -no FSTYPE "${S}3")" = ext4 ] && [ "$(lsblk -no FSTYPE "${S}4")" = vfat ] || { echo "PARO: ${S}3/${S}4 não são o CarinaeOS antigo."; exit 1; }
for n in 3 4; do montada "${S}$n" && { echo "PARO: ${S}$n está montada."; exit 1; }; done
M=$(mktemp -d)
sudo mount -o ro "${S}3" "$M"; grep -q '^NAME="CarinaeOS"' "$M/etc/os-release" 2>/dev/null && ok3=yes || ok3=no; sudo umount "$M"
sudo mount -o ro "${S}4" "$M"; [ -d "$M/EFI" ] && ok4=yes || ok4=no; sudo umount "$M"; rmdir "$M"
[ $ok3 = yes ] && [ $ok4 = yes ] || { echo "PARO: não confirmei que ${S}3/${S}4 são o CarinaeOS antigo."; exit 1; }
S_INI=$(inicio "${S}3"); S_TAM=$(( $(inicio "${S}5") - S_INI ))
[ $(( $(inicio "${S}2") + $(tam "${S}2") )) -le $S_INI ] || { echo "PARO: as contas do Samsung não batem certo."; exit 1; }

echo
lsblk -o NAME,SIZE,FSTYPE,LABEL "$W" "$S"; echo
echo "A) WDC:     o C: \"Windows HD\" passa para 200 GB (ocupa $(( USO / 1024 )) GB); nasce \"DISCO WDC\" com $(( LIVRE_W / GIB )) GB."
echo "B) Samsung: APAGA ${S}3 (CarinaeOS antigo, 80 GB) e ${S}4 (o arranque dele); nasce \"DISCO SAMSUNG\" com $(( S_TAM / GIB )) GB."
echo "   ARQUIVOS e Novo volume ficam como estão."
read -r -p "Para continuar, escreva DIVIDIR DISCOS: " resp
[ "$resp" = "DIVIDIR DISCOS" ] || { echo "Não escreveu DIVIDIR DISCOS: não mexi em nada."; exit 1; }

# ======== A) WDC ========
echo "== A) a reduzir o C: (o ntfsresize pode ter de arrumar ficheiros; demora uns minutos)"
VOL=$(( C_SET * 512 - 1048576 ))                                  # o volume 1 MiB mais pequeno do que a partição
printf 'y\n' | sudo ntfsresize --force --no-progress-bar --size "$VOL" "${W}3" | grep -iE "resiz|relocat|error|erro|success|complet" || true
NOVO=$(sudo ntfsresize --info --force "${W}3" | sed -n 's/^Current volume size: \([0-9]*\).*/\1/p')
[ "${NOVO:-0}" -le $(( C_SET * 512 )) ] || { echo "PARO: o C: não diminuiu (o disco não foi mexido)."; exit 1; }
echo "   o C: tem agora $(( NOVO / 1073741824 )) GB"
echo ", $C_SET" | sudo sfdisk --no-reread --no-tell-kernel -N 3 "$W" >/dev/null
echo "start=$C_FIM, size=$LIVRE_W, type=$TIPO_NTFS, name=\"DISCO WDC\"" | sudo sfdisk --no-reread --no-tell-kernel --append "$W" >/dev/null
sudo partx -u "$W" || true; sudo udevadm settle; sleep 1
[ "$(tam "${W}3")" = "$C_SET" ] && [ "$(inicio "${W}5")" = "$C_FIM" ] || { echo "PARO: as partições do WDC não ficaram como esperado — diga ao Claude."; lsblk "$W"; exit 1; }
sudo ntfs-3g.probe --readonly "${W}3" && echo "   Windows HD: bem" || echo "   Windows HD: o Windows vai verificar o disco no próximo arranque (normal)"
sudo mkfs.ntfs -f -q -L "DISCO WDC" "${W}5" && echo "   DISCO WDC: pronto"

# ======== B) Samsung ========
echo "== B) a apagar o CarinaeOS antigo do Samsung"
PG4=$(sudo blkid -s PARTUUID -o value "${S}4")
for n in $(sudo efibootmgr -v | grep -i "$PG4" | sed -n 's/^Boot\([0-9A-F]\{4\}\).*/\1/p'); do
    echo "   menu do PC: sai Boot$n"; sudo efibootmgr -q -b "$n" -B
done
sudo wipefs -q -a "${S}3"; sudo wipefs -q -a "${S}4"
sudo sfdisk --no-reread --no-tell-kernel --delete "$S" 3 4 >/dev/null
sudo partx -d --nr 3:4 "$S" || true
echo "start=$S_INI, size=$S_TAM, type=$TIPO_NTFS, name=\"DISCO SAMSUNG\"" | sudo sfdisk --no-reread --no-tell-kernel --append "$S" >/dev/null
sudo partx -a --nr 3 "$S" 2>/dev/null || sudo partx -u "$S" || true
sudo udevadm settle; sleep 1
[ "$(inicio "${S}3")" = "$S_INI" ] || { echo "PARO: a partição nova do Samsung não ficou como esperado — diga ao Claude."; lsblk "$S"; exit 1; }
sudo mkfs.ntfs -f -q -L "DISCO SAMSUNG" "${S}3" && echo "   DISCO SAMSUNG: pronto"

echo "== o GRUB (sai o CarinaeOS antigo)"
sudo update-grub 2>&1 | grep -iE "found|done" | tail -6
echo; lsblk -o NAME,SIZE,FSTYPE,LABEL "$W" "$S"
echo "== feito $(date '+%H:%M'). Agora junte \"DISCO WDC\" e \"DISCO SAMSUNG\" pelo \"Juntar discos\"."
