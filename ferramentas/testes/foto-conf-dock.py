#!/usr/bin/python3
"""Configurações › Dock › Cor e vidro: grava ~/.config/carinaeos-dock.json e fotografa a página.
Uso: foto-conf-dock.py CONFIGURACOES.PY"""
import base64, json, os, runpy, sys, tempfile
casa = tempfile.mkdtemp()
os.environ['HOME'] = casa
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
alvo = os.path.abspath(sys.argv[1])
sys.path.insert(0, '/usr/share/carinaeos/comum')
import base  # noqa: E402
from PySide6.QtCore import QTimer, QBuffer, QIODevice  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402,F401
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402

falhas = [0]
DOCK = os.path.join(casa, '.config/carinaeos-dock.json')


def ok(c, t):
    print('  %s %s' % ('ok  ' if c else 'FALHA', t), flush=True)
    falhas[0] += 0 if c else 1


def dock():
    try:
        return json.load(open(DOCK))
    except Exception:
        return {}


orig_load = QQmlApplicationEngine.load


def load(self, qml):
    orig_load(self, qml)
    w = self.rootObjects()[0]
    aj = self.rootContext().contextProperty('ajustes')

    def tirar(nome):
        img = w.grabWindow()
        b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 80)
        s = base64.b64encode(bytes(b.data())).decode()
        print('@foto %s' % nome)
        for k in range(0, len(s), 3000):
            print(s[k:k + 3000])
        print('@fim', flush=True)
    passos = [
        lambda: aj.definirAparenciaDock('corFundo', '#1d1b2e'),
        lambda: ok(dock().get('corFundo') == '#1d1b2e', 'cor do fundo gravada'),
        lambda: aj.definirAparenciaDock('corFundo', 'azul'),
        lambda: ok(dock().get('corFundo') == '#1d1b2e', 'cor inválida recusada'),
        lambda: aj.definirAparenciaDock('opacidade', 0.55),
        lambda: ok(dock().get('opacidade') == 0.55, 'opacidade gravada'),
        lambda: aj.definirAparenciaDock('vidro', True),
        lambda: ok(dock().get('vidro') is True, 'vidro ligado'),
        lambda: tirar('dock'),
        lambda: aj.definirAparenciaDock('opacidade', -1),
        lambda: ok('opacidade' not in dock(), 'opacidade volta à do modelo'),
        lambda: aj.definirAparenciaDock('corFundo', ''),
        lambda: ok('corFundo' not in dock() and dock().get('vidro') is True, 'cor volta à do modelo (o vidro fica)'),
        lambda: base.QGuiApplication.quit(),
    ]

    def seguinte(i=[0]):
        passos[i[0]]()
        i[0] += 1
        if i[0] < len(passos):
            QTimer.singleShot(400, seguinte)
    QTimer.singleShot(1500, seguinte)


QQmlApplicationEngine.load = load
sys.argv = [alvo, 'dock']
try:
    runpy.run_path(alvo, run_name='__main__')
except SystemExit:
    pass
print('FALHAS: %d' % falhas[0])
sys.exit(1 if falhas[0] else 0)
