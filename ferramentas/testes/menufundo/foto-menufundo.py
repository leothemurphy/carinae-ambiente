#!/usr/bin/python3
"""O menu novo do papel de parede: arrumado em grupos, cada opção faz o que fazia (foto @foto/@fim)."""
import base64, os, sys, tempfile, shutil, time
from PySide6.QtCore import QObject, Slot, Property, QBuffer, QIODevice, QMetaObject, Q_ARG, Qt, QPoint
from PySide6.QtGui import QGuiApplication, QWindow
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest
pasta = os.path.abspath(sys.argv[1]); casa = os.environ['HOME']
class Aj(QObject):
    def __init__(self): super().__init__(); self.feito = []
    @Property(str, constant=True)
    def casa(self): return casa
    @Slot(str, result=str)
    def ler(self, f): return ''
    @Slot(str, str, result=bool)
    def gravar(self, f, t): return True
    @Slot(str, result=str)
    def correr(self, c): return ''
    @Slot(str)
    def registar(self, c): self.feito.append(c)
d = tempfile.mkdtemp(); shutil.copy(os.path.join(pasta, 'MenuFundo.qml'), d)
open(os.path.join(d, 'Main.qml'), 'w').write('''import QtQuick
import QtQuick.Window
import CarinaeOS.Base
import CarinaeOS.Compat as C
Window { id: fundo; width: 1280; height: 800; visible: true; color: "#c0703a"
    MenuFundo { id: menuFundo; objectName: "mf"; fundo: fundo; menu: menu }
    C.Menu {
        id: menu
        C.MenuItem { text: "Mudar o papel de parede…"; icon: "preferences-desktop-wallpaper"; onClicked: ajudante.registar("papel") }
        C.MenuItem { text: "Telas…"; icon: "preferences-desktop-display"; onClicked: ajudante.registar("telas") }
        C.MenuItem { text: "Zonas para organizar janelas…"; icon: "view-grid"; onClicked: ajudante.registar("zonas") }
        C.MenuItem { text: "Abrir o terminal aqui"; icon: "utilities-terminal"; onClicked: ajudante.registar("terminal") }
        C.MenuItem { text: "Configurações…"; icon: "preferences-system"; onClicked: ajudante.registar("config") }
        C.MenuItem { text: "Adicionar widget…"; icon: "list-add"; onClicked: ajudante.registar("widget") }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Mostrar os ícones da área de trabalho"; icon: "user-desktop"; onClicked: ajudante.registar("icones") }
        C.MenuItem { visible: false; text: "Nova pasta"; icon: "folder-new" }
        C.MenuItem { text: "Abrir a pasta da área de trabalho"; icon: "folder-open"; onClicked: ajudante.registar("pasta") }
        C.MenuItem { separator: true }
        C.MenuItem { section: true; text: "Área: PRINCIPAL" }
        C.MenuItem { text: "Renomear esta área…"; icon: "edit-rename"; onClicked: ajudante.registar("renomear") }
        C.MenuItem { text: "Papel de parede, Dock e apps desta área…"; icon: "configure"; onClicked: ajudante.registar("personalizar") }
        C.MenuItem { text: "Nova área de trabalho"; icon: "list-add"; enabled: false }
        C.MenuItem { text: "Apagar esta área (as janelas passam para outra)"; icon: "edit-delete"; onClicked: ajudante.registar("apagar") }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Recarregar o ambiente"; icon: "view-refresh"; onClicked: ajudante.registar("recarregar") }
    }
}''')
app = QGuiApplication(sys.argv); aj = Aj()
m = QQmlApplicationEngine()
m.addImportPath(os.path.join(pasta, 'stubs'))
m.rootContext().setContextProperty('ajudante', aj)
m.load(os.path.join(d, 'Main.qml'))
assert m.rootObjects(), 'não carregou'
w = m.rootObjects()[0]
falhas = 0
def ok(c, t):
    global falhas; print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True); falhas += 0 if c else 1
def esperar(s):
    fim = time.time() + s
    while time.time() < fim: app.processEvents(); time.sleep(0.02)
from PySide6.QtQuick import QQuickWindow
mf = w.findChild(QQuickWindow, 'mf')
assert mf is not None, 'sem o menu'
esperar(0.5)
QMetaObject.invokeMethod(mf, 'abrir', Q_ARG('QVariant', 300), Q_ARG('QVariant', 200))
esperar(0.8)
ok(mf.isVisible(), 'o menu abriu')
v = lambda x: x.toVariant() if hasattr(x, 'toVariant') else x
at = v(mf.property('atalhos')); me = v(mf.property('mesa')); ar = v(mf.property('area')); fi = v(mf.property('fim'))
ok(len(at) == 4 and len(me) == 4 and len(ar) == 4 and len(fi) == 1, 'grupos: 4 atalhos, %d da área de trabalho, %d da área, %d no fim' % (len(me), len(ar), len(fi)))
ok(mf.property('tituloArea') == 'PRINCIPAL', 'o nome da área: %s' % mf.property('tituloArea'))
img = mf.grabWindow(); b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'PNG')
s64 = base64.b64encode(bytes(b.data())).decode()
print('@foto menu')
for k in range(0, len(s64), 3000): print(s64[k:k + 3000])
print('@fim', flush=True)
# carregar em "Terminal" (3.º atalho)
cw = mf.width() - 24 - 20
QTest.mouseClick(mf, Qt.LeftButton, Qt.NoModifier, QPoint(int(12 + 10 + cw * 2.5 / 4), 10 + 10 + 39)); esperar(0.5)
ok(aj.feito == ['terminal'] and not mf.isVisible(), 'carregar no Terminal faz o mesmo que antes e fecha: %s' % aj.feito)
print('falhas:', falhas, flush=True)
sys.exit(1 if falhas else 0)
