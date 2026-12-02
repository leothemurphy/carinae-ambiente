#!/usr/bin/python3
"""Liga (ou desliga) os ícones da área de trabalho no Fundo.qml: acrescenta o "Mesa { … }" e as linhas
do menu do papel de parede. Cada linha nova leva a marca "// CarinaeOS-mesa".
  ligar-mesa.py FUNDO.qml            liga (não faz nada se já estiver)
  ligar-mesa.py FUNDO.qml --tirar    tira só as linhas com a marca"""
import re, sys
f = sys.argv[1]
s = open(f, encoding='utf-8').read()
M = '   // CarinaeOS-mesa'
if '--tirar' in sys.argv:
    s = '\n'.join(l for l in s.split('\n') if not l.endswith(M))
    open(f, 'w', encoding='utf-8').write(s)
    sys.exit(0)
if M in s:
    print('já ligado'); sys.exit(0)
linhas = s.split('\n')
i_menu = next(i for i, l in enumerate(linhas) if re.match(r'^    C\.Menu \{', l))
linhas.insert(i_menu, '    Mesa { id: mesa; anchors.fill: parent; visible: fundo.principal && !fundo.aoVivo; fundo: fundo }' + M)
i_conf = next(i for i, l in enumerate(linhas) if 'text: "Configurações…"' in l)
novas = [
    '        C.MenuItem { separator: true; visible: fundo.principal }' + M,
    '        C.MenuItem { visible: fundo.principal; text: mesa.mostrar ? "Esconder os ícones da área de trabalho" : "Mostrar os ícones da área de trabalho"; icon: "user-desktop"; onClicked: mesa.alternar() }' + M,
    '        C.MenuItem { visible: fundo.principal && mesa.mostrar; text: "Nova pasta"; icon: "folder-new"; onClicked: mesa.novaPasta() }' + M,
    '        C.MenuItem { visible: fundo.principal && mesa.mostrar; text: "Organizar os ícones"; icon: "view-sort-ascending"; onClicked: mesa.organizar() }' + M,
    '        C.MenuItem { visible: fundo.principal; text: "Abrir a pasta da área de trabalho"; icon: "folder-open"; onClicked: Sistema.executar("carinaeos-arquivos " + Areas.aspas(mesa.pasta)) }' + M,
]
linhas[i_conf + 1:i_conf + 1] = novas
open(f, 'w', encoding='utf-8').write('\n'.join(linhas))
print('ligado')
