#!/usr/bin/python3
"""Teste do Documentos no aspeto Carinae (de teste): abre, um clique num PDF / foto / texto / vídeo mostra-o
à direita, dois painéis, copiar de um lado para o outro. Tira fotos (base64 no registo, entre @foto e @fim).
Uso: QT_QPA_PLATFORM=offscreen python3 testar-carinae.py <arquivos.py> <pasta-de-capturas>"""
import base64
import gc
import os
import runpy
import shutil
import subprocess
import sys
import tempfile

PROG, CAPT = sys.argv[1], sys.argv[2]
os.makedirs(CAPT, exist_ok=True)
casa = tempfile.mkdtemp(prefix='casa-')
os.environ['HOME'] = casa
os.environ['XDG_RUNTIME_DIR'] = tempfile.mkdtemp(prefix='run-')
os.environ['CARINAE_ARQUIVOS_ESTILO'] = 'carinae'
pasta = os.path.join(casa, 'Documentos')
outra = os.path.join(casa, 'Transferências')
os.makedirs(os.path.join(pasta, 'Impressão 3D'))
os.makedirs(outra)

# um PDF pequeno, feito à mão (2 páginas com texto)
def pdf(caminho):
    objs = []
    objs.append(b'<< /Type /Catalog /Pages 2 0 R >>')
    objs.append(b'<< /Type /Pages /Kids [3 0 R 5 0 R] /Count 2 >>')
    for n, txt in ((4, b'Medidas da sala - pagina 1'), (6, b'Pagina 2: sensor de presenca')):
        objs.append(b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents %d 0 R /Resources << /Font << /F1 7 0 R >> >> >>' % n)
        corpo = b'BT /F1 28 Tf 60 760 Td (' + txt + b') Tj ET'
        objs.append(b'<< /Length %d >>\nstream\n' % len(corpo) + corpo + b'\nendstream')
    objs.append(b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')
    out = b'%PDF-1.4\n'
    pos = []
    for i, o in enumerate(objs, 1):
        pos.append(len(out))
        out += b'%d 0 obj\n' % i + o + b'\nendobj\n'
    xref = len(out)
    out += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objs) + 1)
    for p in pos:
        out += b'%010d 00000 n \n' % p
    out += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objs) + 1, xref)
    open(caminho, 'wb').write(out)


pdf(os.path.join(pasta, 'medidas-sala.pdf'))
open(os.path.join(pasta, 'notas.txt'), 'w').write('Lista de compras\n- filamento PLA\n- sensor LD2410\n' * 20)
if shutil.which('ffmpeg'):
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc=duration=4:size=320x240:rate=15',
                    '-pix_fmt', 'yuv420p', os.path.join(pasta, 'video-teste.mp4')], check=False)
for n in ('caixa-sensor-v3.stl', 'caixa-sensor-v3.gcode'):
    open(os.path.join(pasta, 'Impressão 3D', n), 'w').write('x' * 1000)
try:
    os.setxattr(os.path.join(pasta, 'medidas-sala.pdf'), 'user.xdg.origin.url', b'https://mail.google.com/anexo/123')
except OSError as e:
    print('  (sem xattr neste disco: %s)' % e)
sys.argv = [PROG, pasta]

falhas = []


def ok(cond, texto):
    print(('  ok   ' if cond else '  FALHA ') + texto, flush=True)
    if not cond:
        falhas.append(texto)


def passos():
    from PySide6.QtCore import Q_ARG, QMetaObject, QTimer, Qt
    from PySide6.QtGui import QGuiApplication, QImage, QColor
    # uma foto para ver ao lado
    im = QImage(800, 500, QImage.Format_RGB32)
    im.fill(QColor('#6d4ae0'))
    im.save(os.path.join(pasta, 'foto-impressao.png'))
    arq = [o for o in gc.get_objects() if type(o).__name__ == 'Arquivos'][0]
    janela = [w for w in QGuiApplication.topLevelWindows() if w.isVisible()][0]
    janela.resize(1400, 860)
    nomes = lambda: [i['nome'] for i in arq._itens]  # noqa: E731

    def captura(nome):
        c = os.path.join(CAPT, 'carinae-%s.png' % nome)
        img = janela.grabWindow()
        img.save(c)
        p = c[:-4] + '.jpg'
        img.scaledToWidth(1100, Qt.SmoothTransformation).save(p, 'JPG', 82)
        dados = base64.b64encode(open(p, 'rb').read()).decode()
        print('@foto %s' % nome)
        for k in range(0, len(dados), 6000):
            print('@b ' + dados[k:k + 6000])
        print('@fim', flush=True)

    def escolher(nome):
        arq.recarregar()
        arq.selecionar(nomes().index(nome), False)

    def painel(nome):
        pilha = [janela.contentItem()]
        while pilha:
            it = pilha.pop()
            if it.objectName() == nome:
                return it
            pilha.extend(it.childItems())
        return None

    def prop(nome):
        p = painel('painelA')
        if p is None:
            falhas.append('não encontrei o painelA')
            return 'sem painel'
        return p.property(nome)

    seq = []

    def depois(ms, f):
        seq.append((ms, f))

    depois(1200, lambda: (ok(arq.caminho == pasta, 'abriu a pasta pedida'), captura('1-pasta')))
    depois(200, lambda: escolher('medidas-sala.pdf'))
    depois(1800, lambda: (ok(prop('itemVer') is not None, 'um clique num PDF abre a vista à direita'), captura('2-pdf')))
    depois(200, lambda: escolher('foto-impressao.png'))
    depois(1200, lambda: captura('3-foto'))
    depois(200, lambda: escolher('notas.txt'))
    depois(1200, lambda: captura('4-texto'))
    if os.path.exists(os.path.join(pasta, 'video-teste.mp4')):
        depois(200, lambda: escolher('video-teste.mp4'))
        depois(2500, lambda: captura('5-video'))
    depois(200, lambda: arq.limparSelecao())
    depois(700, lambda: ok(prop('itemVer') is None, 'sem nada escolhido a vista fecha'))
    # dois painéis
    depois(200, lambda: (QMetaObject.invokeMethod(janela, 'ligarDuplo', Q_ARG('QVariant', True)), janela.resize(1640, 900)))
    depois(1500, lambda: (ok(janela.property('duplo') is True, 'dois painéis ligados'),
                          ok(painel('painelB') is not None, 'o segundo painel é um Documentos inteiro (Painel.qml)'),
                          ok(painel('painelB') is not None and painel('painelB').property('ativo') is True, 'o painel novo fica ativo')))
    b = []

    def segundo():
        bb = [o for o in gc.get_objects() if type(o).__name__ == 'Arquivos' and o is not arq]
        ok(len(bb) == 1, 'o segundo painel existe')
        if bb:
            b.append(bb[0])
            bb[0].entrar(outra)
    depois(200, segundo)
    depois(600, lambda: (escolher('notas.txt'), captura('6-dois-paineis')))
    depois(300, lambda: arq.enviarSelecaoPara(outra, False))
    depois(2500, lambda: (ok(os.path.exists(os.path.join(outra, 'notas.txt')), 'copiar para o outro painel'),
                          ok(os.path.exists(os.path.join(pasta, 'notas.txt')), 'o original fica (copiar, não mover)'),
                          captura('7-copiado')))
    depois(300, lambda: b and b[0].criarPastaCom('Nova pasta'))
    depois(800, lambda: ok(os.path.isdir(os.path.join(outra, 'Nova pasta')), 'nova pasta no segundo painel'))
    depois(200, lambda: arq.alternarTema())
    depois(900, lambda: captura('8-escuro'))
    depois(3000, lambda: captura('9-claro-depois'))
    depois(200, lambda: QGuiApplication.quit())
    total = 0
    for ms, f in seq:
        total += ms
        QTimer.singleShot(total, f)
    QTimer.singleShot(total + 5000, lambda: (falhas.append('não fechou a tempo'), QGuiApplication.quit()))


ns = runpy.run_path(PROG, run_name='teste')
g = ns['main'].__globals__
marca_original = g['marca']


def marca(texto):
    marca_original(texto)
    print('  marca:', texto, flush=True)
    if texto.startswith('pronto'):
        from PySide6.QtCore import QTimer
        QTimer.singleShot(500, passos)


g['marca'] = marca
ns['main']()
print('FALHAS: %d' % len(falhas))
sys.exit(1 if falhas else 0)
