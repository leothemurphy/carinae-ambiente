#!/usr/bin/python3
"""Liga (ou tira) o menu novo do papel de parede no Fundo.qml: o botão direito abre o MenuFundo (que lê as
opções do menu antigo, que fica lá); um clique no papel de parede fecha-o.
Linhas novas com a marca "// CarinaeOS-menufundo"; a linha mudada leva "// CarinaeOS-menufundo-troca".
  ligar-menufundo.py FUNDO.qml            liga
  ligar-menufundo.py FUNDO.qml --tirar    volta ao que era"""
import re, sys
f = sys.argv[1]
M = '   // CarinaeOS-menufundo'
T = '   // CarinaeOS-menufundo-troca'
s = open(f, encoding='utf-8').read()
linhas = s.split('\n')
if '--tirar' in sys.argv:
    out = []
    for l in linhas:
        if l.endswith(M): continue
        if l.endswith(T): l = l[:-len(T)].replace('menuFundo.abrir(', 'menu.open(')
        out.append(l)
    open(f, 'w', encoding='utf-8').write('\n'.join(out)); print('tirado'); sys.exit(0)
if any(l.endswith(M) or l.endswith(T) for l in linhas):
    print('já ligado'); sys.exit(0)
i = next(i for i, l in enumerate(linhas) if 'if (rato.button === Qt.RightButton) menu.open(rato.x, rato.y)' in l)
ind = re.match(r'\s*', linhas[i]).group(0)
linhas[i] = linhas[i].replace('menu.open(', 'menuFundo.abrir(') + T
linhas.insert(i, ind + 'menuFundo.fechar()' + M)
i_menu = next(i for i, l in enumerate(linhas) if re.match(r'^    C\.Menu \{', l))
linhas.insert(i_menu, '    MenuFundo { id: menuFundo; fundo: fundo; menu: menu }' + M)
open(f, 'w', encoding='utf-8').write('\n'.join(linhas))
print('ligado')
