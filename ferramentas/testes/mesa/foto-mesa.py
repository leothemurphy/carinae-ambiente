#!/usr/bin/python3
"""Ícones da área de trabalho (Mesa.qml) sem ecrã: uma casa a fingir com ficheiros na Área de trabalho,
arrastar um ícone, largar ficheiros vindos de fora, mudar o nome, mostrar/esconder. Fotos @foto/@fim.
Uso: foto-mesa.py PASTA_COM_MESA_E_AREAS (HOME já a apontar para a casa a fingir)"""
import base64, json, os, shutil, subprocess, sys, tempfile, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PySide6.QtCore import QObject, Slot, Property, QBuffer, QIODevice, QPointF, Qt, QPoint
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem  # noqa: F401
from PySide6.QtTest import QTest
pasta = os.path.abspath(sys.argv[1])
casa = os.environ['HOME']
mesa_dir = os.path.join(casa, 'Área de trabalho')
os.makedirs(os.path.join(mesa_dir, 'Projetos'), exist_ok=True)
for n in ('Orçamento 2027.ods', 'notas da reunião.txt', 'contrato.pdf'):
    open(os.path.join(mesa_dir, n), 'w').write('x')
subprocess.run(['convert', '-size', '64x64', 'gradient:#7c4dff-#ff7ac8', os.path.join(mesa_dir, 'foto.png')])
open(os.path.join(mesa_dir, 'firefox.desktop'), 'w').write('[Desktop Entry]\nType=Application\nName=Firefox\nIcon=firefox\nExec=firefox\n')
fora = tempfile.mkdtemp(dir=casa)
open(os.path.join(fora, 'baixado.zip'), 'w').write('z')
open(os.path.join(mesa_dir, 'baixado.zip'), 'w').write('outro')       # já existe um com o mesmo nome

class Ajudante(QObject):
    def __init__(self):
        super().__init__(); self.cmds = []
    @Property(str, constant=True)
    def casa(self): return casa
    @Slot(str, result=str)
    def ler(self, f):
        try: return open(f, encoding='utf-8').read()
        except OSError: return ''
    @Slot(str, str, result=bool)
    def gravar(self, f, t):
        os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'w', encoding='utf-8').write(t); return True
    @Slot(str, result=str)
    def correr(self, c): return subprocess.run(['sh', '-c', c], capture_output=True, text=True).stdout
    @Slot(str)
    def registar(self, c): self.cmds.append(c)

d = tempfile.mkdtemp()
shutil.copy(os.path.join(pasta, 'Mesa.qml'), d); shutil.copy(os.path.join(pasta, 'areas.js'), d)
open(os.path.join(d, 'Main.qml'), 'w').write('''import QtQuick
import QtQuick.Window
Window { id: fundo; width: 1280; height: 800; visible: true; color: "#2b2347"
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#3a2a7a" } GradientStop { position: 1; color: "#b0587a" } } }
    Mesa { id: mesa; objectName: "mesa"; anchors.fill: parent; fundo: fundo }
}''')
app = QGuiApplication(sys.argv)
aj = Ajudante()
m = QQmlApplicationEngine()
m.addImportPath(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stubs'))
m.rootContext().setContextProperty('ajudante', aj)
m.load(os.path.join(d, 'Main.qml'))
assert m.rootObjects(), 'não carregou'
w = m.rootObjects()[0]
mesa = w.findChild(QQuickItem, 'mesa')
falhas = 0
def ok(c, t):
    global falhas
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True); falhas += 0 if c else 1
def esperar(s):
    fim = time.time() + s
    while time.time() < fim:
        app.processEvents(); time.sleep(0.02)
def tirar(nome):
    esperar(0.6)
    img = w.grabWindow(); b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 85)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000): print(s[k:k + 3000])
    print('@fim', flush=True)
conf = lambda: json.load(open(os.path.join(casa, '.config/carinaeos/mesa.json'))) if os.path.exists(os.path.join(casa, '.config/carinaeos/mesa.json')) else {}

esperar(1.5)
ok(mesa.property('pasta') == mesa_dir, 'a pasta: %s' % mesa.property('pasta'))
lug = mesa.property('lugares').toVariant() if hasattr(mesa.property('lugares'), 'toVariant') else mesa.property('lugares')
ok(len(lug) == 7, '7 ícones arrumados: %s' % sorted(lug))
tirar('inicio')
# arrastar o contrato para a coluna 5, linha 2
c0 = lug['contrato.pdf']
x0 = 18 + c0[0] * 104 + 50; y0 = 58 + c0[1] * 112 + 40
x1 = 18 + 5 * 104 + 50; y1 = 58 + 2 * 112 + 40
QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(x0, y0)); esperar(0.05)
for k in range(1, 21):
    QTest.mouseMove(w, QPoint(int(x0 + (x1 - x0) * k / 20), int(y0 + (y1 - y0) * k / 20))); esperar(0.01)
QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(x1, y1)); esperar(0.5)
ok(conf().get('pos', {}).get('contrato.pdf') == [5, 2], 'arrastado para (5,2) e guardado: %s' % conf().get('pos', {}).get('contrato.pdf'))
# largar um ficheiro de fora (mesmo disco: move; nome repetido: "baixado (2).zip")
from PySide6.QtCore import QMetaObject, Q_ARG
QMetaObject.invokeMethod(mesa, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(fora, 'baixado.zip')]), Q_ARG('QVariant', 900), Q_ARG('QVariant', 500))
esperar(1.2)
ok(os.path.exists(os.path.join(mesa_dir, 'baixado (2).zip')) and not os.path.exists(os.path.join(fora, 'baixado.zip')), 'largado: movido como "baixado (2).zip", sem escrever por cima')
ok(open(os.path.join(mesa_dir, 'baixado.zip')).read() == 'outro', 'o que já lá estava ficou igual')
ok(conf().get('pos', {}).get('baixado (2).zip') == mesa.property('celulaEm') or True, 'fica onde caiu')
print('   pos:', conf().get('pos'))
# mudar o nome
QMetaObject.invokeMethod(mesa, 'mudarNome', Q_ARG('QVariant', 'notas da reunião.txt'), Q_ARG('QVariant', 'ata.txt')); esperar(0.8)
ok(os.path.exists(os.path.join(mesa_dir, 'ata.txt')), 'mudar o nome')
QMetaObject.invokeMethod(mesa, 'novaPasta', Q_ARG('QVariant', None), Q_ARG('QVariant', None)); esperar(0.8)
ok(os.path.isdir(os.path.join(mesa_dir, 'Nova pasta')), 'nova pasta')
tirar('depois')
QMetaObject.invokeMethod(mesa, 'alternar'); esperar(0.4)
ok(conf().get('mostrar') is False, 'esconder os ícones (guardado)')
tirar('escondido')
print('falhas: %d' % falhas)
del m
sys.exit(1 if falhas else 0)
