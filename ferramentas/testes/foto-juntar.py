#!/usr/bin/python3
"""Fotografa a janela do Juntar discos (os dois ecrãs) com um motor falso. Uso: foto-juntar.py JUNTAR.PY
As fotos saem em base64 entre marcas @foto NOME / @fim (para se verem a partir do registo do CI)."""
import base64, importlib.util, json, os, sys, tempfile

falso = os.path.join(tempfile.mkdtemp(), 'motor.py')
G = 2**30
def P(dev, et, fs, tam, livre, disco, ddev, dbytes, pode=True, motivo='', externo=False, junto='', montada=''):
    return dict(dispositivo='/dev/' + dev, nome=dev, etiqueta=et, fs=fs, uuid=dev, bytes=int(tam * G), livre=int(livre * G) if livre >= 0 else -1,
                disco=disco, externo=externo, montada=montada, pode=pode, motivo=motivo, verificar=False,
                disco_dev='/dev/' + ddev, disco_bytes=int(dbytes * G), junto=junto)
partes = [
    P('sda1', '', 'vfat', 0.6, 0.5, 'WDC WD5000AAKX', 'sda', 465.8, False, 'É a partição de arranque (EFI)'),
    P('sda2', '', 'ext4', 2, 1.2, 'WDC WD5000AAKX', 'sda', 465.8, False, 'É o arranque de outro sistema'),
    P('sda3', 'fedora', 'btrfs', 463.2, 300, 'WDC WD5000AAKX', 'sda', 465.8, False, 'Tem um sistema Linux instalado'),
    P('sdb2', 'ARQUIVOS', 'ntfs', 230, 179.5, 'SAMSUNG HD502HJ', 'sdb', 465.8, montada='/media/leo/ARQUIVOS'),
    P('sdb3', '', 'ext4', 80, 60, 'SAMSUNG HD502HJ', 'sdb', 465.8),
    P('sdb4', '', 'vfat', 0.5, 0.4, 'SAMSUNG HD502HJ', 'sdb', 465.8, False, 'É a partição de arranque (EFI)'),
    P('sdb5', 'Novo volume', 'ntfs', 155.2, 20, 'SAMSUNG HD502HJ', 'sdb', 465.8),
    P('sdd1', 'HD EXTERNO', 'exfat', 931, 500, 'WD Elements', 'sdd', 931.5, externo=True),
]
juntos = [dict(nome='Arquivo', ponto='/media/juntos/Arquivo', montado=True, bytes=465 * G, livre=260 * G,
               particoes=[dict(dispositivo='/dev/sdb2', etiqueta='ARQUIVOS', pasta='ARQUIVOS', fs='ntfs', ligada=True, bytes=230 * G, livre=int(179.5 * G)),
                          dict(dispositivo='/dev/sdb3', etiqueta='', pasta='Disco sdb3', fs='ext4', ligada=True, bytes=80 * G, livre=60 * G),
                          dict(dispositivo='/dev/sdd1', etiqueta='HD EXTERNO', pasta='HD EXTERNO', fs='exfat', ligada=False, bytes=931 * G)],
               faltam=['/dev/sdd1'])]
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
    ecras = [('junto', None), ('disco', 1), ('disco', 0), ('novo', None)]
    if k > 0:
        tirar('%d-%s' % (k, ecras[k - 1][0]))
    if k >= len(ecras):
        QGuiApplication.quit(); return
    tipo, ind = ecras[k]
    w.setProperty('selTipo', tipo)
    w.setProperty('selI', ind or 0)
    if tipo == 'novo':
        w.setProperty('escolhidas', ['sdb3', 'sdb5'])
    QTimer.singleShot(700, passo)


app = QGuiApplication(sys.argv)
j = m.Juntar()
motor = m.QQmlApplicationEngine()
motor.rootContext().setContextProperty('juntar', j)
motor.load(os.path.join(os.path.dirname(os.path.abspath(sys.argv[1])), 'Main.qml'))
j.atualizar()
QTimer.singleShot(1200, passo)
ret = app.exec()
del motor            # (a janela sai antes do objeto «juntar», para não dar erros ao fechar)
sys.exit(ret)
