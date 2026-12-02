#!/usr/bin/python3
"""Liga (ou desliga) os widgets no Fundo.qml: acrescenta o "Widgets { … }" e a linha "Adicionar widget…"
do menu do papel de parede. Cada linha nova leva a marca "// CarinaeOS-widgets".
  ligar-widgets.py FUNDO.qml            liga (não faz nada se já estiver)
  ligar-widgets.py FUNDO.qml --tirar    tira só as linhas com a marca"""
import re, sys
f = sys.argv[1]
s = open(f, encoding='utf-8').read()
M = '   // CarinaeOS-widgets'
if '--tirar' in sys.argv:
    s = '\n'.join(l for l in s.split('\n') if not l.endswith(M))
    open(f, 'w', encoding='utf-8').write(s)
    sys.exit(0)
if M in s:
    print('já ligado'); sys.exit(0)
linhas = s.split('\n')
i_menu = next(i for i, l in enumerate(linhas) if re.match(r'^    C\.Menu \{', l))
# o vidro líquido precisa da imagem do papel de parede ("imagem"); sem ela fica só o vidro escuro
papel = 'imagem' if any(re.match(r'^\s+id: imagem\b', l) for l in linhas) else 'null'
# z: 1 = por cima dos ícones da área de trabalho (seja qual for a ordem das linhas), por baixo das janelas
linhas.insert(i_menu, '    Widgets { id: widgets; anchors.fill: parent; z: 1; visible: !fundo.aoVivo; fundo: fundo; papel: ' + papel + ' }' + M)
i_conf = next(i for i, l in enumerate(linhas) if 'text: "Configurações…"' in l)
linhas.insert(i_conf + 1, '        C.MenuItem { text: "Adicionar widget…"; icon: "list-add"; onClicked: widgets.escolher() }' + M)
open(f, 'w', encoding='utf-8').write('\n'.join(linhas))
print('ligado')
