#!/usr/bin/python3
"""Widgets da área de trabalho (Widgets.qml) sem ecrã: relógio e tempo, a tocar agora, estado do PC, notas.
Adicionar, mover, escrever uma nota, remover. Fotos @foto/@fim.
Uso: foto-widgets.py PASTA (HOME já a apontar para uma casa a fingir)"""
import base64, json, os, shutil, sys, subprocess, tempfile, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PySide6.QtCore import QObject, Slot, Property, Signal, QBuffer, QIODevice, QMetaObject, Q_ARG, Qt, QPoint
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem  # noqa: F401
from PySide6.QtTest import QTest
pasta = os.path.abspath(sys.argv[1])
casa = os.environ['HOME']
cfg = os.path.join(casa, '.config/carinaeos'); os.makedirs(cfg, exist_ok=True)
subprocess.run(['convert', '-size', '200x200', 'gradient:#ff7ac8-#7c4dff', os.path.join(casa, 'capa.png')])
agora = int(time.time() * 1000)
json.dump({'lista': [
    {'id': 'relogio-a', 'tipo': 'relogio', 'ecra': 'HDMI-1', 'x': 900, 'y': 70},
    {'id': 'musica-a', 'tipo': 'musica', 'ecra': 'HDMI-1', 'x': 880, 'y': 270},
    {'id': 'pc-a', 'tipo': 'pc', 'ecra': 'HDMI-1', 'x': 940, 'y': 430},
    {'id': 'notas-a', 'tipo': 'notas', 'ecra': 'DESLIGADO-9', 'x': 40, 'y': 420}],
    'cidade': {'nome': 'Lisboa', 'pais': 'Portugal', 'lat': 38.72, 'lon': -9.14},
    'tempo': {'quando': agora, 'lat': 38.72, 'lon': -9.14, 'temp': 17, 'cod': 2, 'dia': True, 'max': 19, 'min': 11}},
    open(os.path.join(cfg, 'widgets.json'), 'w'))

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
    def correr(self, c):
        self.cmds.append(c)
        if 'curl' in c: return ''          # sem internet nos testes
        return subprocess.run(['sh', '-c', c], capture_output=True, text=True).stdout
    @Slot(str)
    def registar(self, c): self.cmds.append(c)

class Jogador(QObject):
    mudou = Signal()
    def __init__(self):
        super().__init__(); self.estado = 2; self.carregou = []
    identity = Property(str, lambda s: 'Carinae Tube', notify=mudou)
    desktopEntry = Property(str, lambda s: 'carinae-tube', notify=mudou)
    track = Property(str, lambda s: 'Take Five', notify=mudou)
    artist = Property(str, lambda s: 'The Dave Brubeck Quartet', notify=mudou)
    artUrl = Property(str, lambda s: 'file://' + os.path.join(casa, 'capa.png'), notify=mudou)
    playbackStatus = Property(int, lambda s: s.estado, notify=mudou)
    canGoNext = Property(bool, lambda s: True, notify=mudou)
    canGoPrevious = Property(bool, lambda s: True, notify=mudou)
    @Slot()
    def PlayPause(self):
        self.estado = 3 if self.estado == 2 else 2; self.carregou.append('PlayPause'); self.mudou.emit()
    @Slot()
    def Next(self): self.carregou.append('Next')
    @Slot()
    def Previous(self): self.carregou.append('Previous')
    @Slot()
    def Raise(self): self.carregou.append('Raise')

d = tempfile.mkdtemp()
shutil.copy(os.path.join(pasta, 'Widgets.qml'), d); shutil.copy(os.path.join(pasta, 'VidroLiquido.qml'), d)
subprocess.run(['convert', '-size', '1280x800', 'plasma:#ff9a3c-#3a2a8a', '-blur', '0x6', os.path.join(casa, 'papel.jpg')])
open(os.path.join(d, 'Main.qml'), 'w').write('''import QtQuick
import QtQuick.Window
Window { id: fundo; width: 1280; height: 800; visible: true; color: "#2b2347"
    property var ecra: ({ name: "HDMI-1" }); property bool principal: true
    Image { id: imagem; anchors.fill: parent; source: "file://" + ajudante.casa + "/papel.jpg"; fillMode: Image.PreserveAspectCrop }
    Widgets { id: widgets; objectName: "widgets"; anchors.fill: parent; z: 1; fundo: fundo; papel: imagem }
}''')
app = QGuiApplication(sys.argv)
aj = Ajudante(); jog = Jogador()
m = QQmlApplicationEngine()
m.addImportPath(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stubs'))
m.rootContext().setContextProperty('ajudante', aj)
m.rootContext().setContextProperty('jogador', jog)
m.load(os.path.join(d, 'Main.qml'))
assert m.rootObjects(), 'não carregou'
w = m.rootObjects()[0]
wg = w.findChild(QQuickItem, 'widgets')
falhas = 0
def ok(c, t):
    global falhas
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True); falhas += 0 if c else 1
def esperar(s):
    fim = time.time() + s
    while time.time() < fim:
        app.processEvents(); time.sleep(0.02)
def tirar(nome):
    esperar(0.8)
    img = w.grabWindow(); b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 85)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000): print(s[k:k + 3000])
    print('@fim', flush=True)
v = lambda x: x.toVariant() if hasattr(x, 'toVariant') else x
conf = lambda: json.load(open(os.path.join(cfg, 'widgets.json')))

esperar(4)          # o estado do PC precisa de duas leituras
meus = v(wg.property('meus'))
ok(len(meus) == 4, '4 widgets neste ecrã (a nota de um ecrã desligado veio para o principal): %d' % len(meus))
ok(v(wg.property('leitor')) is not None, 'encontrou o leitor que está a tocar')
ok(any('df -Pk' in c for c in aj.cmds), 'estado do PC: lê o disco')
ok(not any('curl' in c for c in aj.cmds), 'tempo guardado há pouco: não foi à internet')
tirar('widgets')
# tocar/pausa
QTest.mouseClick(w, Qt.LeftButton, Qt.NoModifier, QPoint(880 + 16 + 100 + 14 + 32 + 10 + 20, 270 + 66 + 30))
esperar(0.3)
print('   botões carregados:', jog.carregou)
# notas: escrever
QTest.mouseClick(w, Qt.LeftButton, Qt.NoModifier, QPoint(40 + 60, 420 + 80))
esperar(0.2)
from PySide6.QtGui import QKeyEvent
from PySide6.QtCore import QEvent
for ch in 'Comprar pão e leite':
    for t in (QEvent.KeyPress, QEvent.KeyRelease):
        QGuiApplication.sendEvent(w, QKeyEvent(t, 0, Qt.NoModifier, ch))
    esperar(0.01)
esperar(1.2)
fn = os.path.join(cfg, 'widgets', 'notas-notas-a.txt')
ok(os.path.exists(fn) and open(fn).read() == 'Comprar pão e leite', 'a nota ficou guardada: %r' % (open(fn).read() if os.path.exists(fn) else None))
# mover um widget com o rato (o relógio)
QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(950, 120)); esperar(0.05)
for k in range(1, 21):
    QTest.mouseMove(w, QPoint(950 - k * 20, 120 + k * 5)); esperar(0.02)
QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(550, 220)); esperar(0.5)
r = [x for x in conf()['lista'] if x['id'] == 'relogio-a'][0]
ok(abs(r['x'] - 500) <= 30 and abs(r['y'] - 170) <= 30, 'o relógio ficou onde se largou: %s,%s' % (r['x'], r['y']))
# adicionar (como no menu do papel de parede) e remover
wg.setProperty('ultimoClique', QPoint(300, 200))
QMetaObject.invokeMethod(wg, 'escolher'); esperar(0.3)
tirar('escolher')
QMetaObject.invokeMethod(wg, 'adicionar', Q_ARG('QVariant', 'pc')); esperar(0.5)
ok(len(conf()['lista']) == 5 and conf()['lista'][-1]['ecra'] == 'HDMI-1', 'adicionado um widget novo neste ecrã')
novo = conf()['lista'][-1]['id']
QMetaObject.invokeMethod(wg, 'remover', Q_ARG('QVariant', novo)); esperar(0.5)
ok(len(conf()['lista']) == 4, 'removido')
QMetaObject.invokeMethod(wg, 'remover', Q_ARG('QVariant', 'notas-a')); esperar(0.5)
ok(not os.path.exists(fn), 'remover a nota apaga o texto dela')
print('   comandos rm:', [c for c in aj.cmds if 'rm ' in c], os.path.exists(fn) and open(fn).read())
tirar('depois')
# a aparência de vidro líquido
QMetaObject.invokeMethod(wg, 'mudarAparencia', Q_ARG('QVariant', 'liquido')); esperar(1.5)
ok(conf().get('aparencia') == 'liquido' and wg.property('liquido'), 'aparência: vidro líquido')
tirar('liquido')
wg.setProperty('ultimoClique', QPoint(640, 300)); QMetaObject.invokeMethod(wg, 'escolher'); esperar(0.3)
tirar('liquido-escolher')
print('falhas:', falhas)
sys.exit(1 if falhas else 0)
