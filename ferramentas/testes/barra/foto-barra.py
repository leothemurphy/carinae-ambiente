#!/usr/bin/python3
"""Barra de cima (Lótus): tira as componentes Simbolo/Pilula/Seta do ficheiro a sério e fotografa a
direita da barra (bandeja com um ícone branco, monitor, rede+som), clara e escura. Fotos @foto/@fim."""
import base64, os, re, sys, tempfile, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PySide6.QtCore import QBuffer, QIODevice
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow  # noqa: F401
src = open(sys.argv[1]).read()
def comp(nome):
    i = src.index('    component %s:' % nome)
    j = src.index('\n    }\n', i) + 7
    return src[i:j]
d = tempfile.mkdtemp()
estrela = os.path.join(d, 'estrela.svg')
open(estrela, 'w').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="#fff" d="M12 2l2 7 7 3-7 2-2 8-2-8-7-2 7-3z"/></svg>')
linhas = []
for escuro in ('false', 'true'):
    linhas.append('''
    Rectangle { width: 700; height: 44; color: %s ? Qt.rgba(0.06,0.055,0.10,0.95) : Qt.rgba(0.93,0.93,0.985,1)
      Item { id: barra%s; property bool escuro: %s
        readonly property color corTexto: escuro ? "#ecebf5" : "#2a2740"
        readonly property color corPilula: escuro ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.58)
        readonly property color corPilulaSobre: escuro ? Qt.rgba(1, 1, 1, 0.17) : Qt.rgba(1, 1, 1, 0.92)
        readonly property color corBordaPilula: escuro ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.85)
        readonly property int alturaPilula: 30 }
    }''' % (escuro, escuro, escuro))
corpo = '\n'.join(comp(n) for n in ('Pilula', 'Seta', 'Simbolo'))
qml = '''import QtQuick
import QtQuick.Window
Window {
    id: janela; width: 700; height: 100; visible: true; color: "#888"
    property bool escuro: false
    Item { id: barra
        property bool escuro: janela.escuro
        readonly property color corTexto: escuro ? "#ecebf5" : "#2a2740"
        readonly property color corPilula: escuro ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.58)
        readonly property color corPilulaSobre: escuro ? Qt.rgba(1, 1, 1, 0.17) : Qt.rgba(1, 1, 1, 0.92)
        readonly property color corBordaPilula: escuro ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.85)
        readonly property int alturaPilula: 30 }
%s
    Rectangle { anchors.fill: parent; color: janela.escuro ? "#15131f" : "#ecebf8"
      Row { anchors.centerIn: parent; spacing: 8
        Pilula { id: pb; width: 90; height: 30
            color: barra.escuro ? (sobre ? barra.corPilulaSobre : barra.corPilula)
                                : (sobre ? Qt.rgba(0.20, 0.17, 0.32, 0.86) : Qt.rgba(0.16, 0.14, 0.26, 0.78))
            border.color: barra.escuro ? barra.corBordaPilula : Qt.rgba(1, 1, 1, 0.35)
            Row { anchors.centerIn: parent; spacing: 8
              Rectangle { width: 16; height: 16; radius: 4; color: "#e07a3f" }
              Image { width: 16; height: 16; source: "file://%s" }
              Rectangle { width: 16; height: 16; radius: 8; color: "#3aa0ff" } } }
        Pilula { width: lt.width + 22; height: 30; Row { id: lt; anchors.centerIn: parent; spacing: 6; Simbolo { nome: "monitor" } Seta {} } }
        Pilula { width: lr.width + 22; height: 30; Row { id: lr; anchors.centerIn: parent; spacing: 6; Simbolo { nome: "wifi" } Simbolo { nome: "som2" } Seta {} } }
        Pilula { width: lr2.width + 22; height: 30; Row { id: lr2; anchors.centerIn: parent; spacing: 6; Simbolo { nome: "cabo" } Simbolo { nome: "som0" } Seta {} } }
        Pilula { width: lr3.width + 22; height: 30; Row { id: lr3; anchors.centerIn: parent; spacing: 6; Simbolo { nome: "semrede" } Simbolo { nome: "som3" } Seta {} } }
      }
    }
}''' % (corpo, estrela)
open(os.path.join(d, 'Main.qml'), 'w').write(qml)
app = QGuiApplication(sys.argv)
m = QQmlApplicationEngine()
m.load(os.path.join(d, 'Main.qml'))
assert m.rootObjects(), 'não carregou'
w = m.rootObjects()[0]
def tirar(nome):
    fim = time.time() + 1
    while time.time() < fim:
        app.processEvents(); time.sleep(0.03)
    img = w.grabWindow(); b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'PNG')
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000):
        print(s[k:k + 3000])
    print('@fim', flush=True)
tirar('claro')
w.setProperty('escuro', True)
tirar('escuro')
del m
