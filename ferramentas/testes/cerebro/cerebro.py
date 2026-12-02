#!/usr/bin/python3
"""CarinaeOS — Cérebro: o histórico do computador em árvore (12, 24, 48 ou 72 horas).
Cada aplicação aparece com o que fez lá dentro: os sites do navegador, os documentos, os comandos de
cada janela do terminal. Um clique abre de novo — e isso também fica no Cérebro.

  carinaeos-cerebro              abre a janela
  carinaeos-cerebro --coletor    o coletor (arranca sozinho com a sessão)
"""
import os
import subprocess
import sys
import threading

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

if '--coletor' in sys.argv:
    import coletor
    raise SystemExit(coletor.main())

for _p in ('/usr/local/share/carinaeos/comum', '/usr/share/carinaeos/comum'):
    if os.path.isdir(_p):
        sys.path.insert(0, _p)
        break
from base import Icones  # noqa: E402

import dados as D  # noqa: E402
from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot  # noqa: E402
from PySide6.QtGui import QGuiApplication, QIcon  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuickControls2 import QQuickStyle  # noqa: E402


def correr(args):
    try:
        subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    except OSError:
        pass


def copiar(texto):
    if os.environ.get('WAYLAND_DISPLAY') and _tem('wl-copy'):
        p = subprocess.Popen(['wl-copy'], stdin=subprocess.PIPE)
    elif _tem('xclip'):
        p = subprocess.Popen(['xclip', '-selection', 'clipboard'], stdin=subprocess.PIPE)
    else:
        QGuiApplication.clipboard().setText(texto)
        return
    p.communicate(texto.encode())


def _app_web(desktop):
    """Se o .desktop é um site/app web do Chrome (ou parecido): o navegador para o abrir com --app."""
    import re
    import shutil
    try:
        t = open(desktop, encoding='utf-8', errors='ignore').read() if desktop else ''
    except OSError:
        return None
    if not re.search(r'--app-id=|--app=|X-CarinaeOS-Site=|StartupWMClass=crx_', t):
        return None
    m = re.search(r'^Exec=(.*)$', t, re.M)
    partes = (m.group(1) if m else '').split()
    if partes and partes[0] == 'flatpak' and 'run' in partes:
        return [p for p in partes if not p.startswith(('--app', '%', '"'))][:4]
    if partes and os.path.exists(partes[0]) or partes and shutil.which(partes[0]):
        return [partes[0]]
    for b in ('google-chrome', 'google-chrome-stable', 'chromium', 'brave-browser', 'microsoft-edge'):
        if shutil.which(b):
            return [b]
    return None


def _tem(x):
    import shutil
    return bool(shutil.which(x))


class Cerebro(QObject):
    mudou = Signal()
    aviso = Signal(str)
    _pronto = Signal(list, int)

    def __init__(self):
        super().__init__()
        self._todos, self._blocos, self._procura = [], [], ''
        self._horas = D.horas_escolhidas()
        self._aCarregar = True
        self._recentes = True
        self._ger = 0
        self._apps = None
        self._pronto.connect(self._recebido)
        self._relogio = QTimer(self)
        self._relogio.setInterval(30000)
        self._relogio.timeout.connect(self.recarregar)
        self._relogio.start()
        QTimer.singleShot(0, self.recarregar)

    # ---- dados -----------------------------------------------------------------------------
    @Slot()
    def recarregar(self):
        self._ger += 1
        g, h, rp = self._ger, self._horas, self._recentes

        def t():
            try:
                if self._apps is None:
                    self._apps = D.Apps()
                else:
                    self._apps.recarregar_se_mudou()
                b = D.arvore(h, apps=self._apps, recentes_primeiro=rp)
            except Exception as e:
                print('cerebro:', e, file=sys.stderr)
                b = []
            self._pronto.emit(b, g)
        threading.Thread(target=t, daemon=True).start()

    def _recebido(self, blocos, g):
        if g != self._ger:
            return
        self._todos = blocos
        self._aCarregar = False
        self._aplicar()

    def _aplicar(self):
        self._blocos = D.filtrar(self._todos, self._procura)
        self.mudou.emit()

    blocos = Property('QVariantList', lambda s: s._blocos, notify=mudou)
    horas = Property(int, lambda s: s._horas, notify=mudou)
    aCarregar = Property(bool, lambda s: s._aCarregar, notify=mudou)
    pausado = Property(bool, lambda s: D.em_pausa(), notify=mudou)

    @Property(str, notify=mudou)
    def resumo(self):
        n = len(self._todos)
        itens = sum(len(b['filhos']) for b in self._todos)
        return '%d %s · %d %s' % (n, 'atividade' if n == 1 else 'atividades', itens,
                                   'coisa aberta' if itens == 1 else 'coisas abertas') if n else ''

    @Slot(int)
    def definirHoras(self, h):
        if h in (12, 24, 48, 72) and h != self._horas:
            self._horas = h
            D.gravar_horas(h)
            self._aCarregar = True
            self.mudou.emit()
            self.recarregar()

    recentesPrimeiro = Property(bool, lambda s: s._recentes, notify=mudou)

    @Slot()
    def alternarOrdem(self):
        self._recentes = not self._recentes
        self._todos = list(reversed(self._todos))
        self._aplicar()

    @Slot(str)
    def procurar(self, t):
        self._procura = t
        self._aplicar()

    @Slot(result=bool)
    def temaEscuro(self):
        try:
            with open(os.path.expanduser('~/.config/carinaeos/aparencia.conf'), encoding='utf-8') as f:
                return any(l.split('=', 1)[-1].strip() == 'escuro' for l in f if l.strip().startswith('tema'))
        except OSError:
            return False

    # ---- abrir de novo -----------------------------------------------------------------------
    @Slot('QVariantMap')
    def abrir(self, n):
        tipo, alvo, app = n.get('tipo'), n.get('alvo') or '', n.get('app') or ''
        if tipo == 'app':
            if app:
                correr(['gio', 'launch', app])
            else:
                self.aviso.emit('Não sei como abrir esta aplicação de novo.')
        elif tipo == 'media':
            if alvo.startswith(('http://', 'https://')):
                correr(['xdg-open', alvo])
            elif app:
                correr(['gio', 'launch', app])
        elif tipo in ('site', 'dominio'):
            nav = _app_web(app)
            if nav:                          # Claude, ChatGPT…: abre a conversa numa janela própria, como a app
                correr(nav + ['--app=' + alvo])
            else:
                correr(['gio', 'launch', app, alvo] if app else ['xdg-open', alvo])
        elif tipo == 'ficheiro':
            if not os.path.exists(alvo):
                self.aviso.emit('Este ficheiro já não existe: %s' % alvo)
            elif app:
                correr(['gio', 'launch', app, alvo])
            else:
                correr(['xdg-open', alvo])
        elif tipo == 'comando':
            copiar(alvo)
            pasta = n.get('pasta') or os.path.expanduser('~')
            correr(['carinae-terminal', '--workdir', pasta] if _tem('carinae-terminal')
                   else ['x-terminal-emulator', '--working-directory=' + pasta])
            self.aviso.emit('Comando copiado. No terminal, cole com Ctrl+Shift+V e carregue Enter.')
        elif tipo == 'janela':
            correr(['carinae-terminal', '--workdir', alvo] if _tem('carinae-terminal')
                   else ['x-terminal-emulator', '--working-directory=' + alvo])
        # o que se abre aqui também fica no Cérebro: daqui a pouco aparece
        QTimer.singleShot(4000, self.recarregar)

    @Slot(str)
    def copiar(self, t):
        copiar(t)
        self.aviso.emit('Copiado.')

    # ---- privacidade -------------------------------------------------------------------------
    @Slot()
    def alternarPausa(self):
        if D.em_pausa():
            os.remove(D.PAUSA)
            self.aviso.emit('A gravar de novo.')
        else:
            os.makedirs(os.path.dirname(D.PAUSA), exist_ok=True)
            open(D.PAUSA, 'w').close()
            self.aviso.emit('Em pausa: nada novo fica anotado até voltar a ligar.')
        self.mudou.emit()

    @Slot()
    def apagarTudo(self):
        D.apagar_tudo()
        self.aviso.emit('O histórico do Cérebro foi apagado. (O histórico dos navegadores fica nos navegadores.)')
        self.recarregar()


def main():
    QQuickStyle.setStyle('Basic')
    app = QGuiApplication(sys.argv)
    app.setApplicationName('carinaeos-cerebro')
    app.setApplicationDisplayName('Cérebro')
    app.setDesktopFileName('carinaeos-cerebro')
    app.setWindowIcon(QIcon.fromTheme('carinaeos-cerebro'))
    r = Cerebro()
    motor = QQmlApplicationEngine()
    motor.addImageProvider('icone', Icones())
    motor.rootContext().setContextProperty('cerebro', r)
    motor.load(os.path.join(AQUI, 'Main.qml'))
    if not motor.rootObjects():
        return 1
    rc = app.exec()
    del motor
    return rc


if __name__ == '__main__':
    sys.exit(main())
