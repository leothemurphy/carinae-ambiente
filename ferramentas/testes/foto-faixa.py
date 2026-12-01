#!/usr/bin/python3
"""Fotografa o lançador (Faixa.qml) em ecrã inteiro, com 70 aplicações a fingir: páginas, pontos, setas, roda.
Uso: foto-faixa.py FAIXA.QML [PASTA_FOTOS]. Fotos em base64 (linhas curtas) entre @foto NOME / @fim."""
import base64, os, sys, tempfile
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PySide6.QtCore import Q_ARG, QTimer, QBuffer, QIODevice, QPointF, QPoint, Qt
from PySide6.QtGui import QGuiApplication, QWheelEvent
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow, QQuickItem  # noqa: F401

faixa = os.path.abspath(sys.argv[1])
d = tempfile.mkdtemp()
nomes = ['Navegador Tor', 'Carinae Documentos', 'Juntar discos', 'Carinae Órbita', 'Deepseek', 'Google Chrome', 'VirtualBox',
         'Terminal', 'Claude', 'WinBox', 'Instalador', 'Timeshift', 'ArtCraft', 'LibreOffice', 'Navegadores', 'alwaysclean',
         'balenaEtcher', 'Celular', 'ChatGPT', 'Configurações', 'Controle parental', 'DeepSeek Harness', 'Digitalizar',
         'ElegooSlicer', 'Facebook', 'Fixo', 'Garrafas', 'GenOffice', 'Gmail', 'Home Assistant', 'ImageMagick', 'Input Method',
         'Pacotes', 'Pedidos', 'Preferências', 'Proton Pass', 'Qt6 Settings', 'VLC', 'ZapZap', 'Restaurar', 'Sublime Text']
nomes += ['App %d' % i for i in range(1, 32)]
itens = ',\n'.join('{ chave: "app%d.desktop", nome: "%s", icone: "ic%d" }' % (i, n, i) for i, n in enumerate(nomes))
open(os.path.join(d, 'Main.qml'), 'w').write('''
import QtQuick
import QtQuick.Window
import "file://%s"
Window {
    width: 1440; height: 900; visible: true; color: "#5b4a8a"
    QtObject {
        id: lpFalso
        property var itens: [%s]
        property var novos: []
        property var recentesHora: ["app1.desktop", "app2.desktop", "app3.desktop"]
        property var usados: []
        property bool visible: true
        function abrir(a) {} function alternarDock(a) {} function menuNaFaixa(a) {} function naDock(a) { return false } function toggle() {}
    }
    Faixa { id: f; objectName: "fx"; anchors.fill: parent; lp: lpFalso }
}
''' % (os.path.dirname(faixa), itens))

app = QGuiApplication(sys.argv)
motor = QQmlApplicationEngine()
motor.addImportPath(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stubs'))
motor.load(os.path.join(d, 'Main.qml'))
if not motor.rootObjects():
    sys.exit(1)
w = motor.rootObjects()[0]
fx = w.findChild(QQuickItem, 'fx')
assert fx is not None, 'sem a Faixa'
falhas = 0


def ok(c, t):
    global falhas
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True)
    falhas += 0 if c else 1


def tirar(nome):
    img = w.grabWindow()
    if len(sys.argv) > 2:
        os.makedirs(sys.argv[2], exist_ok=True)
        img.save(os.path.join(sys.argv[2], 'faixa-%s.png' % nome))
    b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 80)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000):
        print(s[k:k + 3000])
    print('@fim', flush=True)


def roda(dy):
    p = QPointF(w.width() / 2, w.height() / 2)
    ev = QWheelEvent(p, w.mapToGlobal(p), QPoint(0, 0), QPoint(0, dy), Qt.NoButton, Qt.NoModifier, Qt.NoScrollPhase, False)
    QGuiApplication.sendEvent(w, ev)


passos = [
    lambda: (fx.metaObject().invokeMethod(fx, 'abrir') if False else None, fx.setProperty('lido', True)),
    lambda: fx.setProperty('maximizado', True),
    lambda: (ok(fx.property('emPaginas'), 'ecrã inteiro: em páginas'),
             ok(fx.property('nPaginas') >= 2, 'muitas aplicações: %d páginas' % fx.property('nPaginas')),
             tirar('1-pagina1')),
    lambda: roda(-120),
    lambda: (ok(fx.property('pagina') == 1, 'roda do rato para baixo: página 2'), tirar('2-pagina2')),
    lambda: roda(120),
    lambda: ok(fx.property('pagina') == 0, 'roda do rato para cima: página 1'),
    lambda: fx.setProperty('organizar', True),
    lambda: (ok(not fx.property('emPaginas'), 'a organizar: volta a ser uma lista que rola'), tirar('3-organizar')),
    lambda: (fx.setProperty('organizar', False), fx.setProperty('maximizado', False)),
    lambda: (ok(not fx.property('emPaginas'), 'a faixa à direita continua a rolar para baixo'), tirar('4-faixa')),
    lambda: fx.setProperty('coresAbertas', True),
    lambda: tirar('5-cores'),
    lambda: (fx.metaObject().invokeMethod(fx, 'gravarCor', Q_ARG('QString', 'cor'), Q_ARG('QVariant', '#1d1b2e')),),
    lambda: (ok(fx.property('corLanc') == '#1d1b2e', 'cor do lançador: roxo escuro'), ok(not fx.property('claro'), 'com fundo escuro, o texto fica claro')),
    lambda: fx.metaObject().invokeMethod(fx, 'gravarCor', Q_ARG('QString', 'opacidade'), Q_ARG('QVariant', 0.6)),
    lambda: ok(abs(fx.property('opacLanc') - 0.6) < 0.01, 'opacidade 60%'),
    lambda: fx.metaObject().invokeMethod(fx, 'gravarCor', Q_ARG('QString', 'cor'), Q_ARG('QVariant', '#f6f4fc')),
    lambda: (ok(fx.property('claro'), 'com fundo branco, o texto fica escuro'), fx.setProperty('coresAbertas', False), fx.setProperty('maximizado', True)),
    lambda: tirar('6-branco-60'),
    lambda: QGuiApplication.quit(),
]


def seguinte(i=[0]):
    passos[i[0]]()
    i[0] += 1
    if i[0] < len(passos):
        QTimer.singleShot(600, seguinte)


QTimer.singleShot(800, seguinte)
r = app.exec()
del motor
print('FALHAS: %d' % falhas)
sys.exit(1 if falhas else r)
