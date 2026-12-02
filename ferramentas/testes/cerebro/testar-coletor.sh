#!/bin/bash
# Cérebro: o coletor apanha uma aplicação a abrir, o ficheiro que recebeu, e a fechar; e o terminal.sh anota.
set -e
P=$1; export HOME=$(mktemp -d -p "$PWD")
mkdir -p $HOME/.local/share/applications
cp /usr/bin/tail $HOME/seguidor-bin
printf '[Desktop Entry]\nType=Application\nName=Seguidor\nExec=%s -f %%U\nIcon=utilities-log-viewer\n' "$HOME/seguidor-bin" > $HOME/.local/share/applications/seguidor.desktop
echo olá > $HOME/notas.txt
CEREBRO_INTERVALO=1 python3 $P/cerebro.py --coletor & C=$!
sleep 2
$HOME/seguidor-bin -f $HOME/notas.txt >/dev/null & T=$!
sleep 3; kill $T; sleep 3
kill $C
cat $HOME/.local/share/carinaeos/cerebro/eventos.jsonl
f=0
grep -q '"tipo": "abriu", "app": "seguidor"' $HOME/.local/share/carinaeos/cerebro/eventos.jsonl && echo "  ok   abriu" || { echo "  FALHA abriu"; f=1; }
grep -q '"tipo": "ficheiro", "app": "seguidor", "caminho": "'$HOME'/notas.txt"' $HOME/.local/share/carinaeos/cerebro/eventos.jsonl && echo "  ok   ficheiro" || { echo "  FALHA ficheiro"; f=1; }
grep -q '"tipo": "fechou", "app": "seguidor"' $HOME/.local/share/carinaeos/cerebro/eventos.jsonl && echo "  ok   fechou" || { echo "  FALHA fechou"; f=1; }
# pausa: nada novo
touch $HOME/.config/carinaeos/cerebro-pausa 2>/dev/null || { mkdir -p $HOME/.config/carinaeos; touch $HOME/.config/carinaeos/cerebro-pausa; }
n=$(wc -l < $HOME/.local/share/carinaeos/cerebro/eventos.jsonl)
CEREBRO_INTERVALO=1 python3 $P/cerebro.py --coletor & C=$!
$HOME/seguidor-bin -f $HOME/notas.txt >/dev/null & T=$!
sleep 3; kill $T $C
[ "$(wc -l < $HOME/.local/share/carinaeos/cerebro/eventos.jsonl)" = "$n" ] && echo "  ok   em pausa não anota" || { echo "  FALHA pausa"; f=1; }
rm $HOME/.config/carinaeos/cerebro-pausa
# terminal
cat > $HOME/t.sh <<EOT
set -o history
. $P/terminal.sh
history -s "echo um"; __cerebro_anotar
cd /tmp; history -s "ls  -la"; __cerebro_anotar
EOT
bash -i $HOME/t.sh >/dev/null 2>&1 || true
cat $HOME/.local/share/carinaeos/cerebro/terminal.tsv
grep -q $'\t/tmp\tls  -la$' $HOME/.local/share/carinaeos/cerebro/terminal.tsv && echo "  ok   terminal" || { echo "  FALHA terminal"; f=1; }
exit $f
