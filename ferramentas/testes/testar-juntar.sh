#!/bin/bash
# Teste do "Juntar discos" com discos virtuais (loop) e um fstab de teste. Corre como root.
set -u
J=${JUNTAR:-$(cd "$(dirname "$0")/../.." && pwd)/dados/usr/lib/carinaeos/juntar}
T=$(mktemp -d)
export CARINAEOS_JUNTAR_TESTE=1 CARINAEOS_FSTAB=$T/fstab CARINAEOS_JUNTOS=$T/juntos.json \
       CARINAEOS_JUNTAR_DISCOS=$T/discos CARINAEOS_JUNTAR_PONTOS=$T/juntos CARINAEOS_JUNTAR_LOG=$T/log CARINAEOS_JUNTAR_RESERVA=50M SUDO_UID=1001
useradd -m -u 1001 leo 2>/dev/null || true
echo "UUID=raiz / ext4 defaults 0 1" > $T/fstab
falhas=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FALHA $1"; falhas=$((falhas+1)); fi; }
truncate -s 2G $T/a.img $T/b.img $T/c.img
A=$(losetup -f --show $T/a.img); B=$(losetup -f --show $T/b.img); C=$(losetup -f --show $T/c.img)
mkfs.ext4 -q -L DADOS $A; mkfs.vfat -n PEN $B >/dev/null; mkfs.ntfs -Q -F -L WIN $C >/dev/null
# o disco A já tem ficheiros da pessoa: têm de continuar lá, intactos
mkdir -p $T/m && mount $A $T/m && echo "meu ficheiro" > $T/m/antigo.txt && umount $T/m
# o C finge ser um Windows (Windows/System32): não se pode juntar
mount $C $T/m && mkdir -p $T/m/Windows/System32 && umount $T/m
udevadm settle
echo "== listar"
out=$($J listar); echo "$out" | python3 -c 'import json,sys; [print("  ", p["nome"], p["fs"], p["etiqueta"], "pode" if p["pode"] else "NÃO: "+p["motivo"]) for p in json.load(sys.stdin) if p["nome"].startswith("loop")]'
ok "o disco do sistema não se pode usar" "echo '$out' | python3 -c 'import json,sys; d=[p for p in json.load(sys.stdin) if p[\"montada\"]==\"/\"]; sys.exit(0 if all(not p[\"pode\"] for p in d) else 1)'"
echo "== criar"
$J criar "Arquivo" $(basename $A) $(basename $B) $(basename $C) | tail -2
ok "recusa juntar uma partição com o Windows" '! [ -s $T/juntos.json ] || ! grep -q Arquivo $T/juntos.json'
$J criar "Arquivo" $(basename $A) $(basename $B) | tail -3
ok "o disco junto está montado" 'mountpoint -q $T/juntos/Arquivo'
ok "as linhas no fstab (com a marca)" 'grep -q "fuse.mergerfs" $T/fstab && grep -c "# CarinaeOS Juntar discos: Arquivo" $T/fstab | grep -q 3'
ok "guardou uma cópia do fstab" 'ls $T/fstab.antes-juntar-* >/dev/null'
ok "o fstab antigo ficou como estava" 'head -1 $T/fstab | grep -q "UUID=raiz"'
echo "ola" > $T/juntos/Arquivo/novo.txt; mkdir -p $T/juntos/Arquivo/Fotos; echo x > $T/juntos/Arquivo/Fotos/f.jpg
ok "escreve-se no disco junto" '[ -f $T/juntos/Arquivo/novo.txt ] && [ -f $T/juntos/Arquivo/Fotos/f.jpg ]'
ok "o ficheiro novo ficou inteiro num dos discos" 'ls $T/discos/*/CarinaeOS-Juntos/novo.txt >/dev/null 2>&1'
ok "os ficheiros antigos do disco A estão lá, intactos" 'grep -q "meu ficheiro" $T/discos/*/antigo.txt'
ok "a pasta é da pessoa" '[ "$(stat -c %u $T/juntos/Arquivo)" = 1001 ]'
est=$($J estado); echo "  estado: $(echo "$est" | head -c 200)"
ok "o estado mostra o disco junto" 'echo "$est" | grep -q "\"Arquivo\""'
ok "uma partição já usada não se pode juntar outra vez" "$J listar | python3 -c 'import json,sys; sys.exit(0 if any(\"Já está no disco junto\" in p[\"motivo\"] for p in json.load(sys.stdin)) else 1)'"
echo "== desfazer"
$J desfazer "Arquivo" | tail -1
ok "o disco junto desapareceu" '! mountpoint -q $T/juntos/Arquivo 2>/dev/null'
ok "as linhas saíram do fstab" '! grep -q "mergerfs\|Juntar discos" $T/fstab'
ok "o fstab voltou ao que era" '[ "$(cat $T/fstab)" = "UUID=raiz / ext4 defaults 0 1" ]'
mount $A $T/m
ok "os ficheiros continuam nas partições" 'grep -q "meu ficheiro" $T/m/antigo.txt && ls $T/m/CarinaeOS-Juntos >/dev/null'
umount $T/m
losetup -d $A $B $C
echo "FALHAS: $falhas"; exit $falhas
