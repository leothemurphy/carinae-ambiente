#!/bin/bash
# CarinaeOS (03/12) — copiar o Windows do SSD para o HD WDC de 500 GB (o do Fedora, que é APAGADO).
# Corre no CarinaeOS, com o Windows desligado. Não mexe no SSD (só lê o Windows de lá).
#  1) confirma que o disco é mesmo o WDC WD5000AAKX de 500 GB e que nada dele está a ser usado;
#  2) pede para escrever APAGAR FEDORA;
#  3) apaga o HD e cria as partições do Windows: arranque (300 MB), reservada (16 MB), C: (o resto) e
#     recuperação (1 GB);
#  4) copia o C: e a recuperação do SSD (só o espaço ocupado, ~110 GB: uns 20 a 30 minutos);
#  5) acerta a cópia para ela saber que agora vive no HD: no registo do Windows copiado, o C: passa a ser
#     a partição nova (assim arranca como C: mesmo com o SSD ligado), e o arranque do Windows (BCD) é
#     copiado para o HD a apontar para as partições novas (troca só os identificadores das partições);
#  6) alarga o C: copiado ao HD todo e junta "Windows (HD)" ao menu de arranque do PC, em último lugar
#     (o CarinaeOS continua a arrancar primeiro).
# O Windows do SSD não é tocado: continua a arrancar como antes, até se decidir apagá-lo.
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
for f in sfdisk wipefs mkfs.vfat ntfsclone ntfsresize ntfs-3g efibootmgr python3; do command -v $f >/dev/null || { echo "PARO: falta o programa $f."; exit 1; }; done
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
# ---- 5) a cópia passa a saber onde vive ----
# os identificadores (GUID) das partições e dos discos, velhos (SSD) e novos (HD)
g() { sudo blkid -s PARTUUID -o value "$1"; }
dg() { sudo blkid -s PTUUID -o value "$1"; }
E_ORIG=$(findmnt -no SOURCE /boot/efi)
case "$E_ORIG" in "$SSD"*) ;; *) echo "PARO: o /boot/efi ($E_ORIG) não está no SSD."; exit 1;; esac
TROCAS="$(dg "$SSD")=$(dg "$ALVO") $(g "$C_ORIG")=$(g "$C") $(g "$E_ORIG")=$(g "$E1") $(g "$R_ORIG")=$(g "$R")"
echo "== trocas de identificadores: $TROCAS"
trocar() {   # trocar FICHEIRO: troca os GUID (no formato binário do Windows) e diz quantas trocas fez
    sudo python3 - "$1" $TROCAS <<'PY'
import sys, uuid
f = sys.argv[1]; d = open(f, 'rb').read(); tot = 0
for par in sys.argv[2:]:
    a, b = par.split('=')
    A, B = uuid.UUID(a).bytes_le, uuid.UUID(b).bytes_le
    n = d.count(A); tot += n; d = d.replace(A, B)
    print('   %s: %d' % (a, n))
open(f, 'wb').write(d); print('   total: %d' % tot)
PY
}
M=$(mktemp -d)
sudo ntfs-3g "$C" "$M"
H=$(sudo find "$M/Windows/System32/config" -maxdepth 1 -iname SYSTEM | head -1)
[ -n "$H" ] || { sudo umount "$M"; echo "PARO: não encontrei o registo (SYSTEM) do Windows copiado."; exit 1; }
sudo cp -a "$H" "$H.antes-hd"
echo "== registo do Windows copiado ($H):"; trocar "$H"
sudo umount "$M"
echo "== o arranque do Windows no HD"
sudo mount "$E1" "$M"
sudo mkdir -p "$M/EFI"
sudo cp -a /boot/efi/EFI/Microsoft "$M/EFI/"
for b in "$M/EFI/Microsoft/Boot/BCD" "$M/EFI/Microsoft/Recovery/BCD"; do
    [ -e "$b" ] || continue
    echo "   $b:"; out=$(trocar "$b"); echo "$out"
    if [ "$b" = "$M/EFI/Microsoft/Boot/BCD" ] && echo "$out" | grep -q "total: 0"; then
        sudo umount "$M"; echo "PARO: o BCD não tinha as partições do SSD — não criei a entrada de arranque."; exit 1
    fi
done
sudo umount "$M"; rmdir "$M"

echo "== a alargar o C: copiado ao HD todo"
yes | sudo ntfsresize --force "$C" >/dev/null
echo "== a verificar"
sudo ntfs-3g.probe --readonly "$C" && echo "C: copiado — bem" || echo "C: copiado — o Windows vai verificar o disco no 1.º arranque (normal depois de alargar)"
echo "== o menu de arranque do PC: Windows (HD) em último (o CarinaeOS continua primeiro)"
ORDEM=$(sudo efibootmgr | sed -n 's/^BootOrder: //p')
sudo efibootmgr -q -c -d "$ALVO" -p 1 -L "Windows (HD)" -l '\EFI\Microsoft\Boot\bootmgfw.efi'
NOVA=$(sudo efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\* Windows (HD).*/\1/p' | tail -1)
[ -n "$NOVA" ] && sudo efibootmgr -q -o "$ORDEM,$NOVA"
sudo efibootmgr | grep -E "^BootOrder|Windows|CarinaeOS"
echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTLABEL "$ALVO"
echo "== feito $(date '+%H:%M'). O Windows antigo no SSD está igual."
echo "   Para experimentar: reinicie e carregue em F9 (menu de arranque da HP) → \"Windows (HD)\"."
