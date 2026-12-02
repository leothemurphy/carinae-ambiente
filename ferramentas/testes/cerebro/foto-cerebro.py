#!/usr/bin/python3
"""Cérebro sem ecrã: casa a fingir, abre a janela, expande ramos e tira fotos (base64 entre @foto/@fim).
Uso: HOME=... foto-cerebro.py PASTA_CEREBRO"""
import base64, os, sys, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
pasta = os.path.abspath(sys.argv[1])
sys.argv = [sys.argv[0]]
sys.path.insert(0, pasta)
import cerebro as R  # noqa: E402
from PySide6.QtCore import QBuffer, QIODevice, QMetaObject, Q_ARG  # noqa: E402
from PySide6.QtGui import QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuickControls2 import QQuickStyle  # noqa: E402

QQuickStyle.setStyle('Basic')
app = QGuiApplication(sys.argv)
r = R.Cerebro()
motor = QQmlApplicationEngine()
motor.addImageProvider('icone', R.Icones())
motor.rootContext().setContextProperty('cerebro', r)
motor.load(os.path.join(pasta, 'Main.qml'))
assert motor.rootObjects(), 'a janela não carregou'
w = motor.rootObjects()[0]
falhas = 0


def ok(c, t):
    global falhas
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True)
    falhas += 0 if c else 1


def esperar(s):
    fim = time.time() + s
    while time.time() < fim:
        app.processEvents(); time.sleep(0.03)


def tirar(nome):
    esperar(0.5)
    img = w.grabWindow()
    b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 82)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000):
        print(s[k:k + 3000])
    print('@fim', flush=True)


def alternar(i):
    QMetaObject.invokeMethod(w, 'alternar', Q_ARG('QVariant', i))


esperar(3)
b = r.blocos
ok(len(b) >= 4, '%d blocos' % len(b))
nomes = [x['titulo'] for x in b]
print('  ', nomes)
ok('Google Chrome' in nomes and 'Terminal' in nomes and 'LibreOffice Calc' in nomes, 'Chrome, Terminal e LibreOffice')
tirar('fechado')
ok('SolidCraft' not in nomes, 'o SolidCraft não aparece (não foi aberto)')
cl = next((x for x in b if x['titulo'] == 'Claude'), None)
ok(cl and [f['titulo'] for f in cl['filhos']] == ['Ajuda com o CarinaeOS - Claude', 'Ícones novos - Claude'], 'Claude: as conversas')
cg = next((x for x in b if x['titulo'] == 'ChatGPT'), None)
ok(cg and cg['filhos'] and 'bacalhau' in cg['filhos'][0]['titulo'], 'ChatGPT: as conversas')
gc = [f for x in b if x['titulo'] == 'Google Chrome' for f in x['filhos']]
ok(not any('claude.ai' in (f['sub'] + f['titulo']) for f in gc), 'o Claude já não fica dentro do Chrome')
ok('Carinae Tube' in nomes, 'o Carinae Tube aparece com os vídeos')
tu = next((x for x in b if x['titulo'] == 'Carinae Tube'), None)
ok(tu and any('montar um PC' in f['titulo'] for f in tu['filhos']), 'o vídeo que se viu')
ch = next(x for x in b if x['titulo'] == 'Google Chrome')
alternar(ch['id'])
gh = next(f for f in ch['filhos'] if f['titulo'] == 'github.com')
alternar(gh['id'])
te = next(x for x in b if x['titulo'] == 'Terminal')
alternar(te['id'])
alternar(te['filhos'][0]['id'])
alternar(tu['id'])
alternar(cl['id'])
tirar('aberto')
rolo = w.findChild(object, 'rolo')
r.procurar('github')
esperar(0.5)
ok(len(r.blocos) == 1 and r.blocos[0]['titulo'] == 'Google Chrome', 'procurar "github" → só o Chrome')
tirar('procura')
r.procurar('')
r.alternarOrdem()
esperar(0.3)
ok(r.blocos[0]['t'] <= r.blocos[-1]['t'], 'pela ordem do dia')
r.alternarOrdem()
r.definirHoras(12)
esperar(2)
ok(r.horas == 12, '12 horas')
w.setProperty('escuro', True)
tirar('escuro')
print('falhas: %d' % falhas)
del motor
sys.exit(1 if falhas else 0)
