#!/usr/bin/python3
"""Widgets da área de trabalho sem ecrã: os 14 widgets, o Casa com um Home Assistant a fingir, mover,
escrever uma nota, marcar uma tarefa, adicionar, remover, vidro escuro e vidro líquido. Fotos @foto/@fim.
Uso: foto-widgets.py PASTA (HOME já a apontar para uma casa a fingir; o HA a fingir em 127.0.0.1:18123)"""
import base64, json, os, shutil, sys, subprocess, tempfile, time
from PySide6.QtCore import QObject, Slot, Property, Signal, QBuffer, QIODevice, QMetaObject, Q_ARG, Qt, QPoint, QEvent
from PySide6.QtGui import QGuiApplication, QKeyEvent
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem  # noqa: F401
from PySide6.QtTest import QTest
pasta = os.path.abspath(sys.argv[1])
casa = os.environ['HOME']
cfg = os.path.join(casa, '.config/carinaeos'); os.makedirs(cfg, exist_ok=True)
json.dump({'url': 'http://127.0.0.1:18123', 'token': 'a-fingir', 'nome': 'Casa do Leo'}, open(os.path.join(cfg, 'casa.json'), 'w'))
subprocess.run(['convert', '-size', '200x200', 'gradient:#ff7ac8-#7c4dff', os.path.join(casa, 'capa.png')])
fotos = os.path.join(casa, 'Imagens'); os.makedirs(fotos, exist_ok=True)
for i, c in enumerate(('#2b6cb0-#f6ad55', '#38a169-#f6e05e')):
    subprocess.run(['convert', '-size', '640x420', 'gradient:' + c, os.path.join(fotos, 'foto%d.jpg' % i)])
# o papel de parede com riscas e letras, para se ver a refração do vidro
subprocess.run(['convert', '-size', '1920x1080', 'plasma:#ff9a3c-#3a2a8a', '-blur', '0x3',
                '(', '-size', '1920x1080', 'pattern:verticalsaw', '-negate', '-alpha', 'set', '-channel', 'A', '-evaluate', 'set', '18%', ')',
                '-composite', '-fill', 'white', '-pointsize', '46', '-annotate', '+60+120', 'CarinaeOS · vidro líquido · CarinaeOS · vidro líquido',
                os.path.join(casa, 'papel.jpg')])
agora = int(time.time() * 1000)
L = [
    {'id': 'relogio-a', 'tipo': 'relogio', 'ecra': 'HDMI-1', 'x': 40, 'y': 60},
    {'id': 'analogico-a', 'tipo': 'analogico', 'ecra': 'HDMI-1', 'x': 400, 'y': 60},
    {'id': 'calendario-a', 'tipo': 'calendario', 'ecra': 'HDMI-1', 'x': 620, 'y': 60},
    {'id': 'musica-a', 'tipo': 'musica', 'ecra': 'HDMI-1', 'x': 40, 'y': 230},
    {'id': 'pc-a', 'tipo': 'pc', 'ecra': 'HDMI-1', 'x': 950, 'y': 60},
    {'id': 'rede-a', 'tipo': 'rede', 'ecra': 'HDMI-1', 'x': 1270, 'y': 60},
    {'id': 'som-a', 'tipo': 'som', 'ecra': 'HDMI-1', 'x': 1590, 'y': 60},
    {'id': 'casa-a', 'tipo': 'casa', 'ecra': 'HDMI-1', 'x': 420, 'y': 380,
     'entidades': ['light.sala', 'switch.cafeteira', 'sensor.temp_sala', 'binary_sensor.porta', 'climate.casa', 'scene.cinema', 'person.leo', 'sensor.consumo']},
    {'id': 'notas-a', 'tipo': 'notas', 'ecra': 'DESLIGADO-9', 'x': 40, 'y': 400},
    {'id': 'tarefas-a', 'tipo': 'tarefas', 'ecra': 'HDMI-1', 'x': 800, 'y': 380, 'itens': [{'t': 'Comprar pão', 'f': False}, {'t': 'Ligar ao técnico', 'f': True}]},
    {'id': 'temporizador-a', 'tipo': 'temporizador', 'ecra': 'HDMI-1', 'x': 1120, 'y': 380, 'minutos': 25},
    {'id': 'contagem-a', 'tipo': 'contagem', 'ecra': 'HDMI-1', 'x': 1490, 'y': 250},
    {'id': 'fotos-a', 'tipo': 'fotos', 'ecra': 'HDMI-1', 'x': 1120, 'y': 580},
    {'id': 'pastas-a', 'tipo': 'pastas', 'ecra': 'HDMI-1', 'x': 40, 'y': 700},
    {'id': 'outra-area', 'tipo': 'pc', 'ecra': 'HDMI-1', 'area': 1, 'x': 700, 'y': 700},
]
json.dump({'lista': L, 'cidade': {'nome': 'Lisboa', 'pais': 'Portugal', 'lat': 38.72, 'lon': -9.14},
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
    def _vol(self): return getattr(self, 'v', 0.6)
    def _pvol(self, v): self.v = v; self.carregou.append('volume=%.2f' % v); self.mudou.emit()
    volume = Property(float, _vol, _pvol, notify=mudou)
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
for f in ('Widgets.qml', 'VidroLiquido.qml'):
    shutil.copy(os.path.join(pasta, f), d)
shutil.copytree(os.path.join(pasta, 'widgets'), os.path.join(d, 'widgets'))
open(os.path.join(d, 'Main.qml'), 'w').write('''import QtQuick
import QtQuick.Window
Window { id: fundo; width: 1920; height: 1080; visible: true; color: "#2b2347"
    property var ecra: Qt.application.screens[0]; property bool principal: true
    Image { id: imagem; anchors.fill: parent; source: "file://" + ajudante.casa + "/papel.jpg"; fillMode: Image.PreserveAspectCrop }
    Widgets { id: widgets; objectName: "widgets"; anchors.fill: parent; z: 1; fundo: fundo; papel: imagem
              ajudanteCasa: "''' + os.path.join(pasta, 'widgets-casa.py') + '''" }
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
    img = w.grabWindow(); b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 82)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000): print(s[k:k + 3000])
    print('@fim', flush=True)
def clicar(x, y):
    QTest.mouseClick(w, Qt.LeftButton, Qt.NoModifier, QPoint(int(x), int(y))); esperar(0.2)
v = lambda x: x.toVariant() if hasattr(x, 'toVariant') else x
conf = lambda: json.load(open(os.path.join(cfg, 'widgets.json')))
reg = os.environ.get('HA_REG', '/tmp/ha.txt')
haLog = lambda: open(reg).read() if os.path.exists(reg) else ''

esperar(5)
meus = v(wg.property('meus'))
ok(len(meus) == len(L) - 1, '%d widgets nesta área e neste ecrã (a nota de um ecrã desligado veio para o principal; o da área 2 não aparece)' % len(meus))
ok(v(wg.property('leitor')) is not None, 'encontrou o leitor que está a tocar')
ok('GET /api/states' in haLog(), 'Casa: perguntou ao Home Assistant')
ok(not any('curl' in c for c in aj.cmds), 'tempo guardado há pouco: não foi à internet')
tirar('escuro')
# Casa: carregar na cafeteira (2.º azulejo)
cx, cy = 420 + 16, 380 + 16 + 26 + 10
clicar(cx + 158 + 70, cy + 32); esperar(1.5)
ok('POST /api/services/switch/toggle {"entity_id": "switch.cafeteira"}' in haLog(), 'Casa: ligar a cafeteira chegou ao Home Assistant')
# Casa: + no aquecimento (5.º azulejo: linha 2, coluna 0) → set_temperature 22.5
clicar(cx + 150 - 4 - 20, cy + 2 * 72 + 32 - 13); esperar(1.5)
ok('climate/set_temperature' in haLog() and '22.5' in haLog(), 'Casa: + no aquecimento pede 22,5°')
# tarefas: marcar a primeira
clicar(800 + 16 + 9, 380 + 16 + 28 + 12); esperar(0.6)
it = [x for x in conf()['lista'] if x['id'] == 'tarefas-a'][0]['itens']
ok(it[0]['f'] is True, 'tarefas: marcada "%s"' % it[0]['t'])
# notas: escrever
clicar(40 + 80, 400 + 80)
for ch in 'Comprar pão e leite':
    for t in (QEvent.KeyPress, QEvent.KeyRelease):
        QGuiApplication.sendEvent(w, QKeyEvent(t, 0, Qt.NoModifier, ch))
    esperar(0.01)
esperar(1.2)
fn = os.path.join(cfg, 'widgets', 'notas-notas-a.txt')
ok(os.path.exists(fn) and open(fn).read() == 'Comprar pão e leite', 'a nota ficou guardada')
clicar(1900, 1000)          # largar o teclado (clicar fora)
# mudar o tamanho da nota pelo canto (no menu: "Ajustar à mão…")
wg.setProperty('ajustarId', 'notas-a'); esperar(0.3)
tirar('ajustar')
QTest.mouseMove(w, QPoint(297, 617)); esperar(0.3)
QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(297, 617)); esperar(0.05)
for k in range(1, 11):
    QTest.mouseMove(w, QPoint(297 + k * 8, 617 + k * 4)); esperar(0.02)
QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(377, 657)); esperar(0.5)
n = [x for x in conf()['lista'] if x['id'] == 'notas-a'][0]
clicar(1900, 1000); ok(wg.property('ajustarId') == '', 'clicar fora acaba o ajustar')
ok(abs(n.get('l', 0) - 350) <= 4 and abs(n.get('a', 0) - 270) <= 4, 'nota maior, puxando o canto: %sx%s' % (n.get('l'), n.get('a')))
# volume da música (a roda do rato em cima do widget)
from PySide6.QtGui import QWheelEvent
from PySide6.QtCore import QPointF
pos = QPointF(250, 280)
QGuiApplication.sendEvent(w, QWheelEvent(pos, pos, QPoint(0, 0), QPoint(0, 120), Qt.NoButton, Qt.NoModifier, Qt.NoScrollPhase, False))
esperar(0.3)
ok(any(c.startswith('volume=0.65') for c in jog.carregou), 'música: a roda sobe o volume do leitor (%s)' % [c for c in jog.carregou if c.startswith('volume')])
# o menu de um widget (botão direito no calendário)
QTest.mouseClick(w, Qt.RightButton, Qt.NoModifier, QPoint(700, 100)); esperar(0.5)
tirar('menu')
clicar(1900, 1050)
# mover o relógio com o rato
QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(100, 120)); esperar(0.05)
for k in range(1, 21):
    QTest.mouseMove(w, QPoint(100 + k * 3, 120 + k * 2)); esperar(0.02)
QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(160, 160)); esperar(0.5)
r = [x for x in conf()['lista'] if x['id'] == 'relogio-a'][0]
ok(abs(r['x'] - 100) <= 12 and abs(r['y'] - 100) <= 12, 'o relógio ficou onde se largou: %s,%s' % (r['x'], r['y']))
# adicionar e remover
wg.setProperty('ultimoClique', QPoint(900, 500))
QMetaObject.invokeMethod(wg, 'escolher'); esperar(0.3)
tirar('escolher')
QMetaObject.invokeMethod(wg, 'adicionar', Q_ARG('QVariant', 'pc')); esperar(0.5)
ok(len(conf()['lista']) == len(L) + 1 and conf()['lista'][-1].get('area') == 0, 'adicionado um widget novo (nesta área)')
novo = conf()['lista'][-1]['id']
QMetaObject.invokeMethod(wg, 'remover', Q_ARG('QVariant', novo)); esperar(0.5)
ok(len(conf()['lista']) == len(L), 'removido')
# vidro líquido
QMetaObject.invokeMethod(wg, 'mudarAparencia', Q_ARG('QVariant', 'liquido')); esperar(2)
ok(conf().get('aparencia') == 'liquido' and wg.property('liquido'), 'aparência: vidro líquido')
tirar('liquido')
# cor e opacidade (de um widget, depois em todos)
QMetaObject.invokeMethod(wg, 'mudar', Q_ARG('QVariant', 'casa-a'), Q_ARG('QVariant', {'cor': '#1d4e89', 'opac': 0.7})); esperar(1)
c = [x for x in conf()['lista'] if x['id'] == 'casa-a'][0]
ok(c.get('cor') == '#1d4e89' and c.get('opac') == 0.7, 'Casa com cor azul a 70%')
tirar('liquido-cor')
QMetaObject.invokeMethod(wg, 'mudarAparencia', Q_ARG('QVariant', 'escuro')); esperar(1.5)
tirar('escuro-cor')
# levar um widget para o outro monitor (só se o teste tiver dois)
ss = app.screens()
print('   ecrãs:', [(x.name(), x.geometry().getRect()) for x in ss])
if len(ss) > 1:
    QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, QPoint(1610, 330)); esperar(0.05)
    for k in range(1, 26):
        QTest.mouseMove(w, QPoint(1610 + k * 24, 330)); esperar(0.02)
    QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, QPoint(2210, 330)); esperar(1.5)
    c = [x for x in conf()['lista'] if x['id'] == 'contagem-a'][0]
    ok(c.get('ecra') == ss[1].name() and c['x'] < 600, 'a Contagem passou para o outro monitor: %s %s,%s' % (c.get('ecra'), c['x'], c['y']))
# a nota removida apaga o texto
QMetaObject.invokeMethod(wg, 'remover', Q_ARG('QVariant', 'notas-a')); esperar(1.2)
ok(not os.path.exists(fn), 'remover a nota apaga o texto dela')
print('falhas:', falhas)
sys.exit(1 if falhas else 0)
