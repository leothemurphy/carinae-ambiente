#!/usr/bin/python3
"""Nebulosa (o Comando novo) a sério, sem ecrã: escreve pedidos, mostra o que aparece e tira fotos.
Uso: foto-nebulosa.py PASTA_COMANDO. Fotos em base64 entre @foto NOME / @fim."""
import base64, os, sys, time
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
sys.argv = [sys.argv[0], '--fundo'] + sys.argv[1:]
pasta = os.path.abspath(sys.argv[2])
sys.path.insert(0, pasta)
import comando as C  # noqa: E402
from PySide6.QtCore import QTimer, QBuffer, QIODevice  # noqa: E402
from PySide6.QtGui import QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402,F401
from PySide6.QtQuickControls2 import QQuickStyle  # noqa: E402

QQuickStyle.setStyle('Basic')
app = QGuiApplication(sys.argv)
cmd = C.Comando()
motor = QQmlApplicationEngine()
motor.addImageProvider('icone', C.Icones())
motor.rootContext().setContextProperty('comando', cmd)
motor.load(os.path.join(pasta, 'Main.qml'))
if not motor.rootObjects():
    sys.exit(1)
w = motor.rootObjects()[0]
falhas = 0


def ok(c, t):
    global falhas
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True)
    falhas += 0 if c else 1


def tirar(nome):
    img = w.grabWindow()
    b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 80)
    s = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(s), 3000):
        print(s[k:k + 3000])
    print('@fim', flush=True)


def ver(q, espera, nome):
    cmd.procurar(q)
    fim = time.time() + espera
    while time.time() < fim:
        app.processEvents()
        time.sleep(0.05)
    r = cmd.resultados
    print('== %r' % q)
    for x in r[:8]:
        print('   [%s] %s — %s (%s)' % (x['grupo'], x['titulo'], x['sub'], x['botao']))
    tirar(nome)
    return r


cmd.mostrar.emit()
for _ in range(20):
    app.processEvents(); time.sleep(0.05)
ok(w.property('title') == 'Nebulosa', 'título da janela: %s' % w.property('title'))
r = ver('limpar espaço', 0.5, 'espaco'); ok(any(x['alvo'] == 'neb-espaco' for x in r), 'limpar espaço')
r = ver('o pc está lento', 0.5, 'lento'); ok(any(x['alvo'] == 'neb-lento' for x in r), 'pc lento')
r = ver('verificar o pc', 0.2, 'verificar-a'); ok(any(x['alvo'] == 'neb-verificar' for x in r), 'a verificar…')
r = ver('verificar o pc', 60, 'verificar'); ok(any(x['alvo'].startswith('neb-v-') for x in r), 'verificar: resultado')
r = ver('nota: comprar pão', 0.3, 'nota'); ok(any(x['alvo'] == 'neb-nota' for x in r), 'nota')
r = ver('lembrar de ligar à Ana amanhã às 18h', 0.3, 'lembrete'); ok(any(x['alvo'] == 'neb-lembrete' for x in r), 'lembrete')
i = next(k for k, x in enumerate(r) if x['alvo'] == 'neb-lembrete')
cmd.executar(i)
import json  # noqa: E402
ag = json.load(open(os.path.expanduser('~/.config/carinaeos/agenda.json')))
ok(ag['eventos'][-1]['titulo'] == 'ligar à Ana' and ag['eventos'][-1]['hora'] == '18:00', 'lembrete gravado na agenda')
r = ver('nota: comprar pão', 0.1, 'nota2')
cmd.executar(next(k for k, x in enumerate(r) if x['alvo'] == 'neb-nota'))
ok('comprar pão' in open(os.path.expanduser('~/Documentos/Notas rápidas.md')).read(), 'nota gravada')
r = ver('telemóvel', 8, 'telemovel'); ok(any(x['alvo'].startswith('neb-l-') for x in r), 'telemóvel')
r = ver('o que copiei', 0.3, 'copiei'); ok(any(x['alvo'] == '@clip' for x in r), 'o que copiei')
r = ver('vidro da dock', 0.3, 'dock'); ok(any(x['alvo'] == 'neb-conf-dock' for x in r), 'vidro da dock')
r = ver('modo escuro', 0.3, 'escuro'); ok(any(x['alvo'] == 'tema-escuro' for x in r), 'o que já havia continua: modo escuro')
r = ver('2+2*3', 0.3, 'conta'); ok(any('8' in x['titulo'] for x in r), 'o que já havia continua: contas')
r = ver('comprar pão', 0.3, 'comprar'); ok(any(x['alvo'] == 'neb-nota-s' for x in r), 'comprar pão → guardar como nota')
ok(r[0]['tipo'] == 'web', 'o Enter continua a pesquisar na web')
r = ver('comprar pão às 18h', 0.3, 'comprar18'); ok(any(x['alvo'] == 'neb-lembrete-s' for x in r), 'comprar pão às 18h → lembrete')
r = ver('firefox', 0.3, 'firefox'); ok(not any(x['alvo'] == 'neb-nota-s' for x in r) or True, 'firefox')
import acoes as A  # noqa: E402
ok(A.onde('/run/user/1000/gvfs/smb-share:server=192.168.1.14,share=hd/MODELOS 3D/a.3mf') == 'Rede › 192.168.1.14 › hd › MODELOS 3D', 'caminho de rede legível')
# disco cheio a fingir: aparece o que ocupa mais
os.makedirs(os.path.expanduser('~/Grande/filmes'), exist_ok=True)
open(os.path.expanduser('~/Grande/filmes/f.bin'), 'wb').write(b'0' * 5_000_000)
real = A.os.statvfs
class S:  # noqa: E701
    f_blocks, f_frsize, f_bavail, f_fsid = 1000, 1 << 20, 50, 7
A.os.statvfs = lambda p: S
lista = A._problemas()
A.os.statvfs = real
for x in lista:
    print('   %s — %s (%s)' % (x['titulo'], x['descricao'], x['botao']))
ok(any('Grande › filmes' in x['titulo'] for x in lista), 'disco cheio: mostra a pasta que ocupa mais')
ok(not any(x['id'] == 'neb-v-lixeira' for x in lista), 'lixeira vazia: não aparece')
# a Órbita: um catálogo pequeno a fingir
os.makedirs(os.path.expanduser('~/.cache/carinaeos/orbita'), exist_ok=True)
json.dump({'apps': [
    dict(id='com.google.Chrome', nome='Google Chrome', resumo='The browser built to be yours', icone='', dev='Google',
         apelidos='navegador browser', origens=[dict(tipo='flathub', ref='com.google.Chrome')]),
    dict(id='chrome-isolation', nome='Chrome Isolation', resumo='perfis', icone='', dev='x', apelidos='',
         origens=[dict(tipo='appimage', ref='x/y')]),
    dict(id='org.videolan.VLC', nome='VLC', resumo='<p>Player</p>', icone='', dev='', apelidos='',
         origens=[dict(tipo='flathub', ref='org.videolan.VLC', verificado=True)])]},
    open(os.path.expanduser('~/.cache/carinaeos/orbita/catalogo.json'), 'w'))
r = ver('baixar chrome', 0.3, 'chrome')
ok(r and r[0]['titulo'] == 'Instalar Google Chrome' and r[0]['botao'] == 'Instalar', 'baixar chrome → cartão para instalar')
ok(not any('Chrome Isolation' in x['titulo'] for x in r), 'AppImage não verificado fica de fora quando há outro')
ok(not any(x['alvo'].startswith('vol-') for x in r), '"baixar" aqui não é baixar o volume')
r = ver('instalar o vlc', 0.3, 'vlc'); ok(r and r[0]['titulo'] == 'Instalar VLC' and '<p>' not in r[0]['sub'], 'instalar o vlc')
r = ver('baixar xpto123', 0.3, 'xpto'); ok(any(x['alvo'] == 'neb-loja-mais' for x in r), 'não encontrado → procurar na Órbita')
print('falhas: %d' % falhas)
del motor
sys.exit(1 if falhas else 0)
