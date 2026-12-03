#!/bin/bash
# CarinaeOS (03/12) — dar ao CarinaeOS o espaço do Windows antigo do SSD.
# (o Windows já corre do HD WDC — "Windows HD" —, testado pelo Leo a 03/12)
#  1) confirma que o Windows HD está no HD e que as partições a apagar são as do Windows antigo do SSD;
#  2) pede para escrever APAGAR WINDOWS SSD;
#  3) apaga do SSD: "Sistema Reservado", o C: antigo e a recuperação antiga;
#     a partição de arranque (100 MB) FICA — é a do CarinaeOS; dela só sai a pasta do Windows antigo
#     (guardada antes em ~/carinaeos-correcoes/ssd/efi-microsoft-antigo.tar) e a entrada "Windows Boot
#     Manager" do menu do PC;
#  4) cria no espaço livre a partição "CarinaeOS-Casa" (~139 GB) e copia para lá a pasta pessoal (/home);
#     o /etc/fstab passa a usá-la a partir do próximo arranque (a cópia antiga só se apaga depois,
#     com o limpar-home-antiga.sh, quando estiver tudo confirmado);
#  5) a partição do CarinaeOS deixa de estar marcada como "partição de arranque" (só a etiqueta);
#  6) junta "Windows HD" ao menu do GRUB.
# Antes de correr: feche os programas (navegador, etc.). No fim: reinicie logo.
#   bash ~/carinaeos-correcoes/ssd/libertar-ssd.sh
set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"
mkdir -p ~/carinaeos-correcoes/ssd
REG=~/carinaeos-correcoes/ssd/libertar.log
exec > >(tee -a "$REG") 2>&1
echo "== $(date '+%d/%m %H:%M') libertar o SSD"
sudo -v
falta=""
for f in sfdisk wipefs partx mkfs.ext4 rsync efibootmgr update-grub blkid findmnt; do command -v $f >/dev/null || falta="$falta $f"; done
[ -z "$falta" ] || { echo "PARO: faltam programas:$falta"; exit 1; }

id_ssd=$(ls /dev/disk/by-id/ata-SanDisk_SD8SB8U* 2>/dev/null | grep -v -- '-part' | head -1 || true)
id_hd=$(ls /dev/disk/by-id/ata-WDC_WD5000AAKX* 2>/dev/null | grep -v -- '-part' | head -1 || true)
[ -n "$id_ssd" ] && [ -n "$id_hd" ] || { echo "PARO: não encontrei o SSD SanDisk ou o HD WDC."; exit 1; }
SSD=$(readlink -f "$id_ssd"); HD=$(readlink -f "$id_hd")
echo "SSD: $SSD $(lsblk -dno MODEL,SIZE "$SSD") · HD do Windows: $HD $(lsblk -dno MODEL,SIZE "$HD")"

# ---- 1) o Windows HD tem de estar bem ----
[ "$(lsblk -no FSTYPE,LABEL "${HD}3" | xargs)" = "ntfs Windows HD" ] || { echo "PARO: ${HD}3 não é o \"Windows HD\"."; exit 1; }
M=$(mktemp -d)
sudo mount -o ro "${HD}1" "$M"
ok_hd=no; [ -e "$M/EFI/Microsoft/Boot/bootmgfw.efi" ] && [ -e "$M/EFI/Microsoft/Boot/BCD" ] && ok_hd=yes
sudo umount "$M"
[ $ok_hd = yes ] || { echo "PARO: o arranque do Windows HD não está no HD."; exit 1; }
EFI_HD_UUID=$(sudo blkid -s UUID -o value "${HD}1")

# ---- as partições do SSD ----
[ "$(findmnt -no SOURCE /)" = "${SSD}5" ] || { echo "PARO: o CarinaeOS não está em ${SSD}5."; exit 1; }
[ "$(findmnt -no SOURCE /boot/efi)" = "${SSD}3" ] || { echo "PARO: o /boot/efi não está em ${SSD}3."; exit 1; }
[ "$(lsblk -no FSTYPE "${SSD}1")" = ntfs ] || { echo "PARO: ${SSD}1 não é o \"Sistema Reservado\" (NTFS)."; exit 1; }
[ "$(lsblk -no FSTYPE "${SSD}2")" = ntfs ] || { echo "PARO: ${SSD}2 não é o Windows antigo (NTFS)."; exit 1; }
[ "$(lsblk -no PARTTYPE "${SSD}4")" = de94bba4-06d1-4d40-a16a-bfd50179d6ac ] || { echo "PARO: ${SSD}4 não é a recuperação do Windows."; exit 1; }
for n in 1 2 4; do
    if lsblk -nro MOUNTPOINTS "${SSD}$n" | grep -q .; then echo "PARO: ${SSD}$n está montada."; exit 1; fi
done
if findmnt -no SOURCE /home | grep -q .; then echo "PARO: o /home já é uma partição à parte ($(findmnt -no SOURCE /home))."; exit 1; fi
INICIO5=$(cat /sys/class/block/$(basename "${SSD}5")/start)
FIM2=$(( $(cat /sys/class/block/$(basename "${SSD}2")/start) + $(cat /sys/class/block/$(basename "${SSD}2")/size) ))
[ "$FIM2" -le "$INICIO5" ] || { echo "PARO: o Windows antigo não está antes do CarinaeOS como esperado."; exit 1; }
TAM=$(( INICIO5 - 2048 ))
HOME_USO=$(sudo du -sxb /home | cut -f1)
[ $(( TAM * 512 )) -gt $(( HOME_USO + 5*1024*1024*1024 )) ] || { echo "PARO: a pasta pessoal não cabe na partição nova."; exit 1; }

echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$SSD"; echo
echo "Vão ser APAGADAS para sempre: ${SSD}1 (Sistema Reservado), ${SSD}2 (o Windows antigo, $(lsblk -no SIZE "${SSD}2")) e ${SSD}4 (recuperação antiga)."
echo "Fica: ${SSD}3 (o arranque) e ${SSD}5 (o CarinaeOS). Nasce: \"CarinaeOS-Casa\" com $(( TAM / 2097152 )) GB para a pasta pessoal ($(( HOME_USO / 1073741824 )) GB)."
read -r -p "Para continuar, escreva APAGAR WINDOWS SSD: " resp
[ "$resp" = "APAGAR WINDOWS SSD" ] || { echo "Não escreveu APAGAR WINDOWS SSD: não mexi em nada."; exit 1; }

# ---- 3) o Windows antigo sai ----
echo "== a guardar e a tirar a pasta do Windows antigo da partição de arranque"
if [ -d /boot/efi/EFI/Microsoft ]; then
    sudo tar -C /boot/efi/EFI -cf ~/carinaeos-correcoes/ssd/efi-microsoft-antigo.tar Microsoft
    sudo chown "$USER" ~/carinaeos-correcoes/ssd/efi-microsoft-antigo.tar
    sudo rm -rf /boot/efi/EFI/Microsoft
fi
PG=$(sudo blkid -s PARTUUID -o value "${SSD}3")
for n in $(sudo efibootmgr -v | grep -i "Windows Boot Manager" | grep -i "$PG" | sed -n 's/^Boot\([0-9A-F]\{4\}\).*/\1/p'); do
    echo "   menu do PC: sai Boot$n (Windows Boot Manager do SSD)"; sudo efibootmgr -q -b "$n" -B
done
echo "== a apagar as partições do Windows antigo"
for n in 1 2 4; do sudo wipefs -q -a "${SSD}$n"; done
sudo sfdisk --no-reread --no-tell-kernel --delete "$SSD" 1 2 4
sudo partx -d --nr 1:2 "$SSD" || true
sudo partx -d --nr 4 "$SSD" || true

# ---- 5) a etiqueta da partição do CarinaeOS ----
sudo sfdisk --no-reread --no-tell-kernel --part-type "$SSD" 5 0FC63DAF-8483-4772-8E79-3D69D8477DE4

# ---- 4) a partição nova para a pasta pessoal ----
echo "== a criar \"CarinaeOS-Casa\""
echo "start=2048, size=$TAM, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4, name=\"CarinaeOS-Casa\"" \
    | sudo sfdisk --no-reread --no-tell-kernel --append "$SSD"
sudo partx -a --nr 1 "$SSD" || sudo partx -u "$SSD" || true
sudo udevadm settle; sleep 1
[ -b "${SSD}1" ] || { echo "PARO: o sistema ainda não vê ${SSD}1 — reinicie e diga ao Claude (nada se perdeu)."; exit 1; }
[ "$(cat /sys/class/block/$(basename "${SSD}1")/start)" = 2048 ] || { echo "PARO: ${SSD}1 não é a partição nova."; exit 1; }
sudo mkfs.ext4 -q -F -L CarinaeOS-Casa "${SSD}1"
CASA_UUID=$(sudo blkid -s UUID -o value "${SSD}1")
echo "== a copiar a pasta pessoal ($(( HOME_USO / 1073741824 )) GB; uns minutos)"
N=$(mktemp -d)
sudo mount "${SSD}1" "$N"
sudo rsync -aHAXx --info=progress2 /home/ "$N/"
sudo rsync -aHAXx --delete /home/ "$N/"          # 2.ª passagem: o que mudou entretanto
sudo umount "$N"; rmdir "$N"
echo "== o /etc/fstab: /home na partição nova (a partir do próximo arranque)"
sudo cp -a /etc/fstab /etc/fstab.antes-casa
grep -q "$CASA_UUID" /etc/fstab || echo "UUID=$CASA_UUID  /home  ext4  defaults,noatime  0  2   # CarinaeOS-Casa (03/12)" | sudo tee -a /etc/fstab >/dev/null
sudo findmnt --verify --tab-file /etc/fstab >/dev/null 2>&1 || { sudo cp -a /etc/fstab.antes-casa /etc/fstab; echo "PARO: o fstab ficou com erros — reposto. Diga ao Claude."; exit 1; }

# ---- 6) Windows HD no GRUB ----
echo "== \"Windows HD\" no menu do GRUB"
sudo tee /etc/grub.d/41_windows-hd >/dev/null <<EOF
#!/bin/sh
# CarinaeOS (03/12): o Windows no HD WDC
exec tail -n +4 \$0
menuentry "Windows HD" --class windows --class os {
    insmod part_gpt
    insmod fat
    search --no-floppy --fs-uuid --set=root $EFI_HD_UUID
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}
EOF
sudo chmod +x /etc/grub.d/41_windows-hd
sudo update-grub 2>&1 | grep -viE "^$" | tail -8

echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$SSD"
echo "== feito $(date '+%H:%M'). Agora REINICIE. Depois do arranque corra:"
echo "   bash ~/carinaeos-correcoes/ssd/limpar-home-antiga.sh"
