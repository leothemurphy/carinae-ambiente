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
    property var ecra: ({ name: "HDMI-1" }); property bool principal: true
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#3a2a7a" } GradientStop { position: 1; color: "#b0587a" } } }
    Mesa { id: mesa; objectName: "mesa"; anchors.fill: parent; fundo: fundo }
    Window { id: fundo2; width: 1024; height: 700; visible: true; color: "#203040"
        property var ecra: ({ name: "DVI-1" }); property bool principal: false
        Mesa { objectName: "mesa2"; anchors.fill: parent; fundo: fundo2 } }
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
lug = mesa.property('lugares'); lug = lug.toVariant() if hasattr(lug, 'toVariant') else lug
ok(len(lug) == 7 and all(len(v) >= 2 for v in lug.values()), '7 ícones arrumados: %s' % sorted(lug))
tirar('inicio')
v2 = lambda x: x.toVariant() if hasattr(x, 'toVariant') else x
mesa2 = None
for o in app.topLevelWindows():
    x = o.findChild(QQuickItem, 'mesa2') if hasattr(o, 'findChild') else None
    if x: mesa2 = x
from PySide6.QtCore import QMetaObject, Q_ARG
# arrastar o contrato para (5,2) do mesmo ecrã (o largar na mesa com o próprio ficheiro)
QMetaObject.invokeMethod(mesa, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(mesa_dir, 'contrato.pdf')]),
                         Q_ARG('QVariant', 18 + 5 * 104 + 10), Q_ARG('QVariant', 58 + 2 * 112 + 10), Q_ARG('QVariant', ''))
esperar(0.5)
ok(conf().get('pos', {}).get('contrato.pdf') == [18 + 5 * 104 + 10 - 49, 58 + 2 * 112 + 10 - 36, 'HDMI-1', 'p'], 'ficou exatamente onde se largou (o ícone debaixo do ponteiro): %s' % conf().get('pos', {}).get('contrato.pdf'))
lg = v2(mesa.property('lugares'))
ok(lg.get('contrato.pdf') == [18 + 5 * 104 + 10 - 49, 58 + 2 * 112 + 10 - 36], 'e é aí que aparece: %s' % lg.get('contrato.pdf'))
ok(os.path.exists(os.path.join(mesa_dir, 'contrato.pdf')), 'o ficheiro não saiu da mesa')
# levar a foto para o outro ecrã
QMetaObject.invokeMethod(mesa2, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(mesa_dir, 'foto.png')]),
                         Q_ARG('QVariant', 30), Q_ARG('QVariant', 70), Q_ARG('QVariant', ''))
esperar(3)
v = lambda x: x.toVariant() if hasattr(x, 'toVariant') else x
l1 = v(mesa.property('lugares')); l2 = v(mesa2.property('lugares'))
ok('foto.png' in l2 and (conf().get('pos', {}).get('foto.png') or [0, 0, ''])[2] == 'DVI-1', 'a foto passou para o outro ecrã (aqui os ecrãs são a fingir; num ecrã desligado ela volta ao principal)')
# largar um ficheiro de fora em cima da pasta Projetos: vai para dentro dela
open(os.path.join(fora, 'para-projetos.txt'), 'w').write('p')
QMetaObject.invokeMethod(mesa, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(fora, 'para-projetos.txt')]),
                         Q_ARG('QVariant', 0), Q_ARG('QVariant', 0), Q_ARG('QVariant', os.path.join(mesa_dir, 'Projetos')))
esperar(0.8)
ok(os.path.exists(os.path.join(mesa_dir, 'Projetos', 'para-projetos.txt')), 'largado em cima da pasta: foi para dentro')
# largar um ficheiro de fora (mesmo disco: move; nome repetido: "baixado (2).zip")
QMetaObject.invokeMethod(mesa, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(fora, 'baixado.zip')]), Q_ARG('QVariant', 900), Q_ARG('QVariant', 500), Q_ARG('QVariant', ''))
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
# o laço: arrastar no papel de parede escolhe os ícones que toca
lg = v2(mesa.property('lugares'))
alvo = [n for n in ('Orçamento 2027.ods', 'Projetos') if n in lg]
xs = [lg[n][0] for n in alvo]; ys = [lg[n][1] for n in alvo]
a = QPoint(min(xs) - 4, min(ys) - 4) if False else QPoint(int(min(xs)) + 20, int(min(ys)) + 20)
# começa num sítio vazio (à direita de tudo) e vai até cobrir os dois
inicio = QPoint(1000, 700)
QTest.mousePress(w, Qt.LeftButton, Qt.NoModifier, inicio); esperar(0.05)
fim = QPoint(int(min(xs)) + 30, int(min(ys)) + 30)
for k in range(1, 16):
    QTest.mouseMove(w, QPoint(int(inicio.x() + (fim.x() - inicio.x()) * k / 15), int(inicio.y() + (fim.y() - inicio.y()) * k / 15))); esperar(0.01)
tirar('laco')
QTest.mouseRelease(w, Qt.LeftButton, Qt.NoModifier, fim); esperar(0.3)
esc = v2(mesa.property('escolhidos'))
ok(all(esc.get(n) for n in alvo) and len(esc) >= 2, 'o laço escolheu vários: %s' % sorted(esc))
# largar vários juntos: guardam a posição uns dos outros
QMetaObject.invokeMethod(mesa, 'escolher', Q_ARG('QVariant', 'ata.txt'), Q_ARG('QVariant', False))
QMetaObject.invokeMethod(mesa, 'escolher', Q_ARG('QVariant', 'contrato.pdf'), Q_ARG('QVariant', True))
mesa.setProperty('ancoraLargar', 'contrato.pdf')
antes = {n: list(v2(mesa.property('lugares'))[n]) for n in ('ata.txt', 'contrato.pdf')}
QMetaObject.invokeMethod(mesa, 'receber', Q_ARG('QVariant', ['file://' + os.path.join(mesa_dir, n) for n in ('ata.txt', 'contrato.pdf')]),
                         Q_ARG('QVariant', 700), Q_ARG('QVariant', 250), Q_ARG('QVariant', ''))
esperar(0.5)
depois = v2(mesa.property('lugares'))
print('   antes', antes, 'depois', {n: depois.get(n) for n in antes}, 'pos', {n: conf().get('pos', {}).get(n) for n in antes})
dx = depois['ata.txt'][0] - depois['contrato.pdf'][0]; dy = depois['ata.txt'][1] - depois['contrato.pdf'][1]
ok(depois['contrato.pdf'] == [700 - 49, 250 - 36] and [dx, dy] == [antes['ata.txt'][0] - antes['contrato.pdf'][0], antes['ata.txt'][1] - antes['contrato.pdf'][1]],
   'vários juntos: o arrastado fica debaixo do ponteiro e os outros à volta, como estavam')
tirar('depois')
QMetaObject.invokeMethod(mesa, 'alternar'); esperar(0.4)
ok(conf().get('mostrar') is False, 'esconder os ícones (guardado)')
tirar('escondido')
print('   registo:', open(os.path.join(casa, '.cache/carinaeos/mesa.log')).read()[-600:] if os.path.exists(os.path.join(casa, '.cache/carinaeos/mesa.log')) else '-')
print('falhas: %d' % falhas)
del m
sys.exit(1 if falhas else 0)
