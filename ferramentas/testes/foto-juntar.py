#!/usr/bin/python3
"""Fotografa a janela do Juntar discos (os dois ecrãs) com um motor falso. Uso: foto-juntar.py JUNTAR.PY
As fotos saem em base64 entre marcas @foto NOME / @fim (para se verem a partir do registo do CI)."""
import base64, importlib.util, json, os, sys, tempfile

falso = os.path.join(tempfile.mkdtemp(), 'motor.py')
partes = [
    dict(dispositivo='/dev/sdb2', nome='sdb2', etiqueta='ARQUIVOS', fs='ntfs', uuid='a', bytes=230 * 2**30, livre=int(179.5 * 2**30), disco='SAMSUNG HD502HJ', externo=False, montada='/media/leo/ARQUIVOS', pode=True, motivo='', verificar=False),
    dict(dispositivo='/dev/sdb3', nome='sdb3', etiqueta='', fs='ext4', uuid='b', bytes=80 * 2**30, livre=60 * 2**30, disco='SAMSUNG HD502HJ', externo=False, montada='', pode=True, motivo='', verificar=False),
    dict(dispositivo='/dev/sdb5', nome='sdb5', etiqueta='Novo volume', fs='ntfs', uuid='c', bytes=int(155.2 * 2**30), livre=int(20 * 2**30), disco='SAMSUNG HD502HJ', externo=False, montada='', pode=True, motivo='', verificar=False),
    dict(dispositivo='/dev/sdd1', nome='sdd1', etiqueta='HD EXTERNO', fs='exfat', uuid='d', bytes=931 * 2**30, livre=500 * 2**30, disco='WD Elements', externo=True, montada='', pode=True, motivo='', verificar=False),
    dict(dispositivo='/dev/sda3', nome='sda3', etiqueta='fedora', fs='btrfs', uuid='e', bytes=463 * 2**30, livre=-1, disco='WDC', externo=False, montada='', pode=False, motivo='Tem um sistema Linux instalado', verificar=False),
]
juntos = [dict(nome='Arquivo', ponto='/media/juntos/Arquivo', montado=True, bytes=465 * 2**30, livre=260 * 2**30,
               particoes=[dict(dispositivo='/dev/sdb2', etiqueta='ARQUIVOS', pasta='ARQUIVOS'),
                          dict(dispositivo='/dev/sdb3', etiqueta='', pasta='Disco sdb3'),
                          dict(dispositivo='/dev/sdb5', etiqueta='Novo volume', pasta='Novo volume')], faltam=[])]
with open(falso, 'w') as f:
    f.write('import sys, json\nprint(json.dumps(%r if sys.argv[1] == "listar" else %r))\n' % (partes, juntos))
os.environ['CARINAEOS_JUNTAR'] = falso
os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')

spec = importlib.util.spec_from_file_location('juntar_janela', sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
from PySide6.QtCore import QTimer, QBuffer, QIODevice
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickWindow  # (para o rootObjects vir como QQuickWindow)

fotos = []


def tirar(nome):
    img = motor.rootObjects()[0].grabWindow()
    if len(sys.argv) > 2:
        os.makedirs(sys.argv[2], exist_ok=True)
        img.save(os.path.join(sys.argv[2], 'juntar-%s.png' % nome))
    b = QBuffer(); b.open(QIODevice.WriteOnly); img.save(b, 'JPG', 85)
    d = base64.b64encode(bytes(b.data())).decode()
    print('@foto %s' % nome)
    for k in range(0, len(d), 3000):          # (linhas curtas: o registo do CI corta as compridas)
        print(d[k:k + 3000])
    print('@fim', flush=True)


def passo(i=[0]):
    w = motor.rootObjects()[0]
    k = i[0]; i[0] += 1
    if k == 0:
        tirar('lista')
        w.setProperty('ecra', 'novo')
        w.setProperty('escolhidas', ['sdb2', 'sdb3', 'sdd1'])
    elif k == 1:
        tirar('novo')
    else:
        QGuiApplication.quit(); return
    QTimer.singleShot(700, passo)


app = QGuiApplication(sys.argv)
j = m.Juntar()
motor = m.QQmlApplicationEngine()
motor.rootContext().setContextProperty('juntar', j)
motor.load(os.path.join(os.path.dirname(os.path.abspath(sys.argv[1])), 'Main.qml'))
j.atualizar()
QTimer.singleShot(1200, passo)
sys.exit(app.exec())
