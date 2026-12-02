#!/usr/bin/python3
"""irPara.js: com janelas a fingir, o clique num aviso traz a janela certa; sem janela, abre o app."""
import os, sys, tempfile, shutil, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PySide6.QtCore import QObject, Slot
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
pasta = os.path.abspath(sys.argv[1])
class Sis(QObject):
    def __init__(self): super().__init__(); self.ativou = []; self.correu = []
    @Slot(result='QVariantList')
    def janelasAbertas(self):
        return [{'id': 11, 'titulo': 'Firefox — notícias', 'nomeApp': 'Firefox', 'icone': 'firefox'},
                {'id': 22, 'titulo': 'Telegram (3)', 'nomeApp': 'Telegram Desktop', 'icone': 'org.telegram.desktop'},
                {'id': 33, 'titulo': 'Claude', 'nomeApp': 'Claude', 'icone': 'claude'}]
    @Slot('qulonglong')
    def ativarJanela(self, i): self.ativou.append(i)
    @Slot(str, 'QJSValue')
    def correr(self, c, f): f.call([])
    @Slot(str)
    def executar(self, c): self.correu.append(c)
d = tempfile.mkdtemp(); shutil.copy(os.path.join(pasta, 'irPara.js'), d)
open(os.path.join(d, 'Main.qml'), 'w').write('''import QtQuick
import "irPara.js" as IrPara
QtObject { Component.onCompleted: {
    IrPara.app(sis, { app: "Telegram Desktop", icone: "org.telegram.desktop" }, true);
    IrPara.app(sis, { app: "Qualquer", icone: "claude" }, false);
    IrPara.app(sis, { app: "Spotify", icone: "spotify" }, false);
} }''')
app = QGuiApplication(sys.argv)
s = Sis()
m = QQmlApplicationEngine(); m.rootContext().setContextProperty('sis', s)
m.load(os.path.join(d, 'Main.qml'))
falhas = 0
def ok(c, t):
    global falhas; print('  %s %s' % ('ok  ' if c else 'FALHA', t)); falhas += 0 if c else 1
ok(s.ativou[:2] == [22, 33], 'trouxe o Telegram (pelo nome) e o Claude (pelo ícone): %s' % s.ativou)
ok(len(s.correu) == 1 and "Name=$n" in s.correu[0] and "Spotify" in s.correu[0], 'sem janela: abre o app pelo nome')
sys.exit(1 if falhas else 0)
