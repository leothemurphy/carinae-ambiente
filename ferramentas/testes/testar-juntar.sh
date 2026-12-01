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
truncate -s 2G $T/a.img $T/b.img $T/c.img $T/l.img $T/k.img
A=$(losetup -f --show $T/a.img); B=$(losetup -f --show $T/b.img); C=$(losetup -f --show $T/c.img)
L=$(losetup -f --show $T/l.img); K=$(losetup -f --show $T/k.img)
mkfs.ext4 -q -L DADOS $A; mkfs.vfat -n PEN $B >/dev/null; mkfs.ntfs -Q -F -L WIN $C >/dev/null
# o disco A já tem ficheiros da pessoa: têm de continuar lá, intactos
mkdir -p $T/m && mount $A $T/m && echo "meu ficheiro" > $T/m/antigo.txt && umount $T/m
# o C finge ser um Windows (Windows/System32): não se pode juntar
mount $C $T/m && mkdir -p $T/m/Windows/System32 && umount $T/m
# L finge ser um Linux instalado em btrfs (como o Fedora: subvolume "root"); K finge ser o /boot de outro sistema
mkfs.ext4 -q -L fedora $L && mount $L $T/m && mkdir -p $T/m/root/etc && echo 'NAME=Fedora' > $T/m/root/etc/os-release && umount $T/m
mkfs.ext4 -q -L boot $K && mount $K $T/m && touch $T/m/vmlinuz-6.1 && mkdir $T/m/grub2 && umount $T/m
udevadm settle
echo "== listar"
out=$($J listar); echo "$out" | python3 -c 'import json,sys; [print("  ", p["nome"], p["fs"], p["etiqueta"], "pode" if p["pode"] else "NÃO: "+p["motivo"]) for p in json.load(sys.stdin) if p["nome"].startswith("loop")]'
ok "o disco do sistema não se pode usar" "echo '$out' | python3 -c 'import json,sys; d=[p for p in json.load(sys.stdin) if p[\"montada\"]==\"/\"]; sys.exit(0 if all(not p[\"pode\"] for p in d) else 1)'"
ok "a lista já põe de fora o Linux, o arranque e o Windows" "echo '$out' | python3 -c 'import json,sys; d={p[\"nome\"]:p for p in json.load(sys.stdin)}; sys.exit(0 if not any(d[n][\"pode\"] for n in (\"$(basename $L)\",\"$(basename $K)\",\"$(basename $C)\")) and d[\"$(basename $A)\"][\"pode\"] and d[\"$(basename $B)\"][\"pode\"] else 1)'"
ok "ao ver, não ficou nada montado" '! findmnt -rn | grep -q carinaeos-juntar-ver && [ -z "$(ls /run/carinaeos-juntar-ver 2>/dev/null)" ]'
ok "recusa um disco com Linux instalado" '$J criar X $(basename $A) $(basename $L) 2>&1 | grep -q "sistema Linux"'
ok "recusa o arranque de outro sistema" '$J criar X $(basename $A) $(basename $K) 2>&1 | grep -q "arranque de outro sistema"'
echo "== uma falha a meio: tudo volta a ficar como estava"
cp $T/fstab $T/fstab.antes-teste
printf '#!/bin/sh\necho "falha de propósito" >&2\nexit 1\n' > $T/mergerfs-falha; chmod +x $T/mergerfs-falha
CARINAEOS_JUNTAR_MERGERFS=$T/mergerfs-falha $J criar "Falha" $(basename $A) $(basename $B) 2>&1 | tail -1
ok "o fstab ficou como estava" 'cmp -s $T/fstab $T/fstab.antes-teste'
ok "não ficou nenhuma partição montada" '! findmnt -rn | grep -q "$T/discos"'
ok "não ficou nenhum disco junto registado" '! grep -q Falha $T/juntos.json 2>/dev/null'
echo "== criar"
$J criar "Arquivo" $(basename $A) $(basename $B) $(basename $C) | tail -2
ok "recusa juntar uma partição com o Windows" '! [ -s $T/juntos.json ] || ! grep -q Arquivo $T/juntos.json'
$J criar "Arquivo" $(basename $A) $(basename $B) | tail -3
ok "o disco junto está montado" 'mountpoint -q $T/juntos/Arquivo'
ok "as linhas no fstab (com a marca)" 'grep -q "fuse.mergerfs" $T/fstab && grep -c "# CarinaeOS Juntar discos: Arquivo" $T/fstab | grep -q 5'
ok "o registo dos discos juntos é legível por todos" '[ "$(stat -c %a $T/juntos.json)" = 644 ]'
ok "guardou uma cópia do fstab" 'ls $T/fstab.antes-juntar-* >/dev/null'
ok "o fstab antigo ficou como estava" 'head -1 $T/fstab | grep -q "UUID=raiz"'
echo "ola" > $T/juntos/Arquivo/novo.txt; mkdir -p $T/juntos/Arquivo/Fotos; echo x > $T/juntos/Arquivo/Fotos/f.jpg
ok "há uma pasta com o nome de cada partição" '[ -d $T/juntos/Arquivo/DADOS ] && [ -d $T/juntos/Arquivo/PEN ]'
echo "da pen" > $T/juntos/Arquivo/PEN/p.txt; echo "dos dados" > $T/juntos/Arquivo/DADOS/d.txt
ok "o que se guarda na pasta PEN fica mesmo na pen" '[ -f $T/discos/$(blkid -s UUID -o value $B)/p.txt ]'
ok "o que se guarda na pasta DADOS fica mesmo no disco A" '[ -f $T/discos/$(blkid -s UUID -o value $A)/d.txt ]'
ok "o que já estava no disco A aparece na pasta DADOS" 'grep -q "meu ficheiro" $T/juntos/Arquivo/DADOS/antigo.txt'
ok "a pasta de trabalho está escondida" '[ -d $T/discos/$(blkid -s UUID -o value $A)/.CarinaeOS-Juntos ] && ! [ -e $T/discos/$(blkid -s UUID -o value $A)/CarinaeOS-Juntos ]'
ok "as pastas das partições no fstab" '[ "$(grep -c " none bind," $T/fstab)" = 2 ]'
ok "escreve-se no disco junto" '[ -f $T/juntos/Arquivo/novo.txt ] && [ -f $T/juntos/Arquivo/Fotos/f.jpg ]'
ok "o ficheiro novo ficou inteiro num dos discos" 'ls $T/discos/*/.CarinaeOS-Juntos/novo.txt >/dev/null 2>&1'
ok "os ficheiros antigos do disco A estão lá, intactos" 'grep -q "meu ficheiro" $T/discos/$(blkid -s UUID -o value $A)/antigo.txt'
ok "a pasta é da pessoa" '[ "$(stat -c %u $T/juntos/Arquivo)" = 1001 ]'
est=$($J estado); echo "  estado: $(echo "$est" | head -c 200)"
ok "o estado mostra o disco junto" 'echo "$est" | grep -q "\"Arquivo\""'
ok "uma partição já usada não se pode juntar outra vez" "$J listar | python3 -c 'import json,sys; sys.exit(0 if any(\"Já está no disco junto\" in p[\"motivo\"] for p in json.load(sys.stdin)) else 1)'"
echo "== um disco junto feito pela versão de antes (pasta à vista, sem as partições nas pastas): atualiza-se"
python3 - "$T" <<'PY'
import json, os, subprocess, sys
T = sys.argv[1]
c = json.load(open(T + '/juntos.json')); j = c[0]
for i in j['particoes']:
    subprocess.run(['umount', os.path.join(j['ponto'], i['pasta'])])
subprocess.run(['umount', j['ponto']])
for i in j['particoes']:
    os.rename(i['ponto'] + '/.CarinaeOS-Juntos', i['ponto'] + '/CarinaeOS-Juntos')
# (na versão de antes guardou-se um ficheiro dentro da pasta PEN do disco junto)
pen = [i for i in j['particoes'] if i['pasta'] == 'PEN'][0]
open(pen['ponto'] + '/CarinaeOS-Juntos/PEN/velho.txt', 'w').write('velho')
linhas = open(T + '/fstab').read().splitlines(); saida = []; k = 0
while k < len(linhas):
    if linhas[k].startswith('# CarinaeOS') and k + 1 < len(linhas) and ' none bind,' in linhas[k + 1]:
        k += 2; continue
    saida.append(linhas[k].replace('/.CarinaeOS-Juntos', '/CarinaeOS-Juntos')); k += 1
open(T + '/fstab', 'w').write('\n'.join(saida) + '\n')
ln = [l for l in saida if 'fuse.mergerfs' in l][0].split()
subprocess.run(['mergerfs', '-o', ln[3].replace(',nofail', ''), ln[0], j['ponto']], check=True)
del j['versao']; json.dump(c, open(T + '/juntos.json', 'w'))
PY
$J atualizar | tail -1
ok "atualizado: a pasta DADOS mostra o disco A inteiro" 'grep -q "meu ficheiro" $T/juntos/Arquivo/DADOS/antigo.txt'
ok "atualizado: o que estava na pasta PEN não se perdeu" '[ "$(cat "$T/juntos/Arquivo/PEN/PEN (do disco junto)/velho.txt")" = velho ]'
ok "atualizado: os ficheiros da raiz continuam à vista" '[ -f $T/juntos/Arquivo/novo.txt ] && [ -f $T/juntos/Arquivo/Fotos/f.jpg ]'
ok "atualizado: o fstab tem as pastas e o nome novo" '[ "$(grep -c " none bind," $T/fstab)" = 2 ] && grep "fuse.mergerfs" $T/fstab | grep -q "/.CarinaeOS-Juntos"'
ok "atualizado: o registo diz versão 2" 'grep -q "\"versao\": 2" $T/juntos.json'
echo "== desfazer"
$J desfazer "Arquivo" | tail -1
ok "o disco junto desapareceu" '! mountpoint -q $T/juntos/Arquivo 2>/dev/null'
ok "não ficou nenhuma pasta de partição montada" '! findmnt -rn | grep -q "$T/juntos"'
ok "as linhas saíram do fstab" '! grep -q "mergerfs\|Juntar discos" $T/fstab'
ok "o fstab voltou ao que era" '[ "$(cat $T/fstab)" = "UUID=raiz / ext4 defaults 0 1" ]'
mount $A $T/m
ok "os ficheiros continuam nas partições" 'grep -q "meu ficheiro" $T/m/antigo.txt && ls $T/m/.CarinaeOS-Juntos >/dev/null && [ -f $T/m/d.txt ]'
umount $T/m
losetup -d $A $B $C $L $K
echo "FALHAS: $falhas"; exit $falhas
