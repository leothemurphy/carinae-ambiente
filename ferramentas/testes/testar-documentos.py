#!/usr/bin/python3
"""Teste do Documentos: modo "escolher" (Abrir/Salvar) e a pasta que se atualiza sozinha.
Uso: QT_QPA_PLATFORM=offscreen python3 testar-documentos.py <arquivos.py> <caso> <pasta-de-capturas>
Casos: salvar, abrir, normal. Sai com 0 se tudo bate certo."""
import gc
import json
import os
import runpy
import sys
import tempfile

PROG, CASO, CAPT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(CAPT, exist_ok=True)
casa = tempfile.mkdtemp(prefix='casa-')
os.environ['HOME'] = casa
os.environ['XDG_RUNTIME_DIR'] = tempfile.mkdtemp(prefix='run-')
pasta = os.path.join(casa, 'Transferências')
os.makedirs(os.path.join(pasta, 'subpasta'))
for n in ('a.txt', 'b.iso', 'c.png'):
    with open(os.path.join(pasta, n), 'w') as f:
        f.write('x')
resposta = os.path.join(casa, 'resposta.json')
if CASO == 'salvar':
    os.environ['CARINAEOS_ESCOLHER'] = json.dumps(dict(
        modo='salvar', titulo='Guardar ficheiro', botao='', multiplos=False, pastas=False,
        filtros=[['Imagem ISO', [[0, '*.iso']]], ['Todos os ficheiros', [[0, '*']]]], filtro=1,
        pasta=pasta, nome='CarinaeOS-1.2-amd64.iso.parte00', ficheiros=[], resposta=resposta))
elif CASO == 'abrir':
    os.environ['CARINAEOS_ESCOLHER'] = json.dumps(dict(
        modo='abrir', titulo='Abrir imagem', botao='', multiplos=True, pastas=False,
        filtros=[['Textos', [[0, '*.txt']]], ['Imagens', [[1, 'image/png']]]], filtro=0,
        pasta=pasta, nome='', ficheiros=[], resposta=resposta))
sys.argv = [PROG] + ([pasta] if CASO == 'normal' else [])

falhas = []


def ok(cond, texto):
    print(('  ok   ' if cond else '  FALHA ') + texto, flush=True)
    if not cond:
        falhas.append(texto)


def passos():
    from PySide6.QtCore import QTimer
    from PySide6.QtGui import QGuiApplication
    arq = [o for o in gc.get_objects() if type(o).__name__ == 'Arquivos'][0]
    janelas = QGuiApplication.topLevelWindows()
    ok(bool(janelas), 'a janela abriu')
    nomes = lambda: [i['nome'] for i in arq._itens]  # noqa: E731

    def captura(nome):
        for w in QGuiApplication.topLevelWindows():
            if hasattr(w, 'grabWindow') and w.isVisible():
                w.grabWindow().save(os.path.join(CAPT, '%s-%s.png' % (CASO, nome)))
                return

    seq = []

    def depois(ms, f):
        seq.append((ms, f))

    if CASO == 'normal':
        depois(1500, lambda: (ok(arq.caminho == pasta, 'abriu a pasta pedida'), captura('1')))
        depois(100, lambda: open(os.path.join(pasta, 'novo-pelo-terminal.iso'), 'w').write('y'))
        depois(1200, lambda: ok('novo-pelo-terminal.iso' in nomes(), 'ficheiro novo aparece sozinho'))
        depois(100, lambda: open(os.path.join(pasta, 'novo-pelo-terminal.iso'), 'a').write('y' * 5000))
        depois(2500, lambda: ok([i for i in arq._itens if i['nome'] == 'novo-pelo-terminal.iso'][0]['tamanhoNum'] == 5001,
                                'o tamanho de um ficheiro a crescer atualiza-se'))
        depois(100, lambda: print('  vigia antes do laço:', arq._vigia.directories(), len(arq._vigia.files()), flush=True))
        # seleção por retângulo: arrastar o rato do vazio (em baixo) até à primeira linha
        def laco(fase):
            from PySide6.QtCore import QPoint, Qt
            from PySide6.QtTest import QTest
            w = [x for x in QGuiApplication.topLevelWindows() if x.isVisible()][0]
            if fase == 0:
                arq.limparSelecao()
                QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(700, 520))
            elif fase < 6:
                QTest.mouseMove(w, QPoint(700 - fase * 20, 520 - fase * 80))
            else:
                captura('laco')
                QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(600, 120))
        for k in range(7):
            depois(150, lambda k=k: laco(k))
        depois(300, lambda: ok(len(arq.selecao) >= 3, 'arrastar no vazio seleciona vários: %s' % [arq._itens[i]['nome'] for i in arq.selecao]))
        depois(100, lambda: os.remove(os.path.join(pasta, 'a.txt')))
        depois(1200, lambda: (ok('a.txt' not in nomes(), 'ficheiro apagado desaparece sozinho'), captura('2'),
                              print('  vigia:', arq._vigia.directories(), len(arq._vigia.files()), 'relógio ativo:', arq._vigia_relogio.isActive(), flush=True)))
        # etiquetas: 5 padrão (não se apagam), criar, mudar o nome/cor, apagar as criadas
        etq = lambda: [(e['nome'], e['padrao']) for e in arq.etiquetas]  # noqa: E731
        depois(100, lambda: ok(sum(1 for _, p in etq() if p) == 5 and len(etq()) == 5, '5 etiquetas padrão: %s' % etq()))
        depois(100, lambda: arq.criarEtiqueta('Trabalho', '#1abc9c', 'folder'))
        depois(100, lambda: ok(('Trabalho', False) in etq(), 'criar uma etiqueta'))
        depois(100, lambda: arq.mudarEtiqueta(0, 'Urgente', '#e84393', ''))
        depois(100, lambda: ok(etq()[0] == ('Urgente', True) and arq.etiquetas[0]['cor'] == '#e84393', 'renomear e mudar a cor de uma padrão'))
        depois(100, lambda: arq.removerEtiqueta(0))
        depois(100, lambda: ok(etq()[0][0] == 'Urgente', 'uma padrão não se apaga'))
        depois(100, lambda: arq.removerEtiqueta([n for n, _ in etq()].index('Trabalho')))
        depois(100, lambda: ok('Trabalho' not in [n for n, _ in etq()], 'apagar uma etiqueta criada'))
        depois(100, lambda: ok(any(n.get('acao') == 'novaEtiqueta' for n in arq.navegacao), '"Nova etiqueta…" na barra lateral'))
        depois(100, lambda: QGuiApplication.quit())
    elif CASO == 'salvar':
        depois(1500, lambda: (ok(arq.caminho == pasta, 'abriu na pasta pedida'),
                              ok(sorted(nomes()) == ['a.txt', 'b.iso', 'c.png', 'subpasta'], 'filtro "Todos" mostra tudo: %s' % nomes()),
                              captura('1')))
        depois(100, lambda: arq.definirFiltroEscolha(0))
        depois(300, lambda: (ok(sorted(nomes()) == ['b.iso', 'subpasta'], 'filtro ISO: %s' % nomes()), captura('2')))
        depois(100, lambda: ok(arq.escolherConfirmar('b.iso') == 'existe', 'nome que já existe pede para substituir'))
        depois(100, lambda: ok(arq.escolherConfirmar('a/b') != '', 'nome com / é recusado'))
        depois(100, lambda: ok(arq.escolherConfirmar('novo.iso') == '', 'salvar com nome novo'))
    elif CASO == 'abrir':
        depois(1500, lambda: (ok(sorted(nomes()) == ['a.txt', 'subpasta'], 'filtro Textos: %s' % nomes()), captura('1')))
        depois(100, lambda: arq.definirFiltroEscolha(1))
        depois(300, lambda: ok(sorted(nomes()) == ['c.png', 'subpasta'], 'filtro por tipo image/png: %s' % nomes()))
        depois(100, lambda: ok(arq.escolherConfirmar('') == 'Escolha um ficheiro', 'sem nada escolhido avisa'))
        depois(100, lambda: arq.selecionar(nomes().index('c.png'), False))
        depois(200, lambda: captura('2'))
        depois(100, lambda: ok(arq.escolherConfirmar('') == '', 'abrir o ficheiro escolhido'))
    total = 0
    for ms, f in seq:
        total += ms
        QTimer.singleShot(total, f)
    QTimer.singleShot(total + 4000, lambda: (falhas.append('não fechou a tempo'), QGuiApplication.quit()))


ns = runpy.run_path(PROG, run_name='teste')      # carrega o programa sem arrancar
g = ns['main'].__globals__
marca_original = g['marca']


def marca(texto):
    marca_original(texto)
    if texto.startswith('pronto'):
        from PySide6.QtCore import QTimer
        QTimer.singleShot(500, passos)


g['marca'] = marca
r = ns['main']()
if CASO in ('salvar', 'abrir'):
    try:
        r = json.load(open(resposta))
    except (OSError, ValueError):
        r = None
    print('  resposta:', r)
    esperado = {'salvar': ['file://' + os.path.join(pasta, 'novo.iso')],
                'abrir': ['file://' + os.path.join(pasta, 'c.png')]}[CASO]
    from urllib.parse import unquote
    ok(r is not None and [unquote(u) for u in r['uris']] == esperado, 'a resposta para o programa: %s' % (r and r['uris']))
    ok(os.path.isfile(os.path.join(casa, '.config/carinaeos/escolher-ultima-pasta')), 'guardou a última pasta')
print('FALHAS: %d' % len(falhas))
sys.exit(1 if falhas else 0)
