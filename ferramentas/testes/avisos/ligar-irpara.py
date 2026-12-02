#!/usr/bin/python3
"""Liga (ou tira) o "clicar no aviso leva ao app" no Avisos.qml e no Central.qml da Aurora.
Cada linha nova leva a marca "// CarinaeOS-irpara".
  ligar-irpara.py PASTA_DO_SHELL            liga (shell/Avisos.qml e barra/Central.qml)
  ligar-irpara.py PASTA_DO_SHELL --tirar    tira só as linhas com a marca"""
import os, re, sys
M = '   // CarinaeOS-irpara'
raiz = sys.argv[1]
fs = {'avisos': os.path.join(raiz, 'shell', 'Avisos.qml'), 'central': os.path.join(raiz, 'barra', 'Central.qml')}
res = []
for k, f in fs.items():
    if not os.path.exists(f):
        res.append('%s: não existe' % k); continue
    s = open(f, encoding='utf-8').read()
    if '--tirar' in sys.argv:
        linhas = [l for l in s.split('\n') if not l.endswith(M)]
        open(f, 'w', encoding='utf-8').write('\n'.join(linhas)); res.append('%s: tirado' % k); continue
    if M in s:
        res.append('%s: já estava' % k); continue
    linhas = s.split('\n')
    i_imp = max(i for i, l in enumerate(linhas) if l.startswith('import '))
    linhas.insert(i_imp + 1, 'import "%sirPara.js" as IrPara' % ('' if k == 'avisos' else '../shell/') + M)
    if k == 'avisos':
        i = next(i for i, l in enumerate(linhas) if 'Notificacoes.acao(cartao.modelData.id, "default");' in l)
        # a seguir ao "else Notificacoes.fechar(...)": trazer o app para a frente
        assert 'Notificacoes.fechar(cartao.modelData.id)' in linhas[i + 1], 'Avisos.qml diferente do esperado'
        ind = re.match(r'\s*', linhas[i]).group(0)
        linhas.insert(i + 2, ind + 'IrPara.app(Sistema, cartao.modelData, cartao.modelData.temPadrao);' + M)
    else:
        i = next(i for i, l in enumerate(linhas) if 'onClicked: Notificacoes.apagarDoHistorico(linhaHist.modelData.id) }' in l)
        j = i - 1
        assert 'acceptedButtons: Qt.RightButton | Qt.MiddleButton' in linhas[j], 'Central.qml diferente do esperado'
        ind = re.match(r'\s*', linhas[j]).group(0)
        # clique (botão esquerdo) numa linha do histórico: vai ao app; direito/meio continua a apagar
        linhas.insert(j, ind + 'MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor' + M)
        linhas.insert(j + 1, ind + '            onClicked: { painel.visible = false; IrPara.app(Sistema, linhaHist.modelData, false); } }' + M)
    open(f, 'w', encoding='utf-8').write('\n'.join(linhas))
    res.append('%s: ligado' % k)
print('; '.join(res))
