#!/usr/bin/python3
"""CarinaeOS — Cérebro: o coletor. Corre em fundo com a sessão (X11 e Wayland) e anota, a cada 20 s,
que aplicações estão abertas e que ficheiros elas abriram. Gasta quase nada: só lê /proc.

  carinaeos-cerebro --coletor     (arranca sozinho com a sessão; só corre um de cada vez)

Grava em ~/.local/share/carinaeos/cerebro/eventos.jsonl (só no seu computador; nada sai daqui).
Guarda no máximo 72 horas. Em pausa (Cérebro › Pausar) não anota nada.
"""
import fcntl
import os
import time

import dados as D

INTERVALO = int(os.environ.get('CEREBRO_INTERVALO', '20'))
IGNORAR = {'carinaeos-cerebro', 'aurora', 'aurora-wl', 'gravidade', 'gravidade-wl', 'carinae-shell',
           'carinaeos-comando', 'carinae-vigia-bandeja', 'carinae-energia', 'carinae-energia-wl'}


def processos():
    """{pid: (argv, cgroup)} dos processos deste utilizador."""
    uid = os.getuid()
    r = {}
    for p in os.listdir('/proc'):
        if not p.isdigit():
            continue
        try:
            if os.stat('/proc/' + p).st_uid != uid:
                continue
            with open('/proc/%s/stat' % p, 'rb') as f:
                st = f.read()
            if st[st.rfind(b')') + 2:st.rfind(b')') + 3] in (b'D', b'Z'):
                continue            # preso à espera do disco/rede, ou a acabar: não se toca
            with open('/proc/%s/cmdline' % p, 'rb') as f:
                argv = [x.decode('utf-8', 'replace') for x in f.read().split(b'\0') if x]
            if not argv:
                continue
            with open('/proc/%s/cgroup' % p) as f:
                cg = f.read()
            if 'app-flatpak-' not in cg and (argv[0].startswith(('/app/', 'bwrap')) or argv[0] == '/usr/bin/bwrap'):
                cg += _flatpak_de(p)
            r[int(p)] = (argv, cg)
        except OSError:
            continue
    return r


_FP = {}


def _flatpak_de(pid):
    """Um programa do Flatpak sem o cgroup do systemd: o nome vem do .flatpak-info dentro dele."""
    if pid in _FP:
        return _FP[pid]
    r = ''
    try:
        for l in open('/proc/%s/root/.flatpak-info' % pid, encoding='utf-8', errors='ignore'):
            if l.startswith('name='):
                r = '\napp-flatpak-%s-0.scope' % l[5:].strip()
                break
    except OSError:
        pass
    _FP[pid] = r
    return r


REDE = ('cifs', 'smb3', 'smbfs', 'nfs', 'nfs4', 'fuse.sshfs', 'fuse.rclone', '9p', 'davfs', 'fuse.gvfsd-fuse',
        'fuse.curlftpfs', 'afs', 'ceph', 'glusterfs')


def pontos_de_rede():
    r = []
    try:
        for l in open('/proc/mounts'):
            p = l.split()
            if len(p) > 2 and p[2] in REDE:
                r.append(p[1].replace('\\040', ' ') + '/')
    except OSError:
        pass
    return tuple(r)


def ficheiros_dos_argumentos(argv, rede=()):
    """Os ficheiros que um programa recebeu ao abrir (ex.: libreoffice planilha.xlsx)."""
    r = []
    for a in argv[1:]:
        if a.startswith('file://'):
            a = D.de_uri(a)
        if not a.startswith('/') or a.startswith(('/proc', '/dev', '/sys', '/tmp', '/run/user', '/usr', '/opt', '/app')) \
                or '/.' in a or a.endswith(('.so', '.py', '.desktop', '.jar', '.asar', '.pak', '.dat', '.bin')):
            continue
        if a.startswith(rede):
            if os.path.splitext(a)[1]:     # num disco de rede não se pergunta nada (pode estar fora)
                r.append(a)
        elif os.path.isfile(a):
            r.append(a)
    return r[:5]


# ---- o que está a tocar (MPRIS): Carinae Tube, VLC, Spotify, os navegadores…
_BUS = [None]


def a_tocar():
    """[(leitor, desktop, titulo, artista, url)] dos que estão a tocar agora."""
    try:
        import dbus
        if _BUS[0] is None:
            _BUS[0] = dbus.SessionBus()
        bus = _BUS[0]
        r = []
        for nome in bus.list_names():
            if not str(nome).startswith('org.mpris.MediaPlayer2.'):
                continue
            try:
                o = bus.get_object(nome, '/org/mpris/MediaPlayer2')
                props = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
                raiz = props.GetAll('org.mpris.MediaPlayer2', timeout=2)
                pl = props.GetAll('org.mpris.MediaPlayer2.Player', timeout=2)
            except Exception:
                continue
            if str(pl.get('PlaybackStatus', '')) != 'Playing':
                continue
            m = pl.get('Metadata', {}) or {}
            titulo = str(m.get('xesam:title', '') or '')
            artista = ', '.join(str(x) for x in (m.get('xesam:artist') or []))
            url = str(m.get('xesam:url', '') or '')
            if titulo or url:
                r.append((str(raiz.get('Identity', '') or nome), str(raiz.get('DesktopEntry', '') or ''), titulo,
                          artista, url))
        return r
    except Exception:
        _BUS[0] = None
        return []


def registar(msg):
    try:
        f = os.path.join(D.PASTA, 'coletor.log')
        if os.path.exists(f) and os.path.getsize(f) > 200000:
            os.replace(f, f + '.1')
        with open(f, 'a', encoding='utf-8') as x:
            x.write('%s %s\n' % (time.strftime('%F %T'), msg))
    except OSError:
        pass


def main():
    os.makedirs(D.PASTA, exist_ok=True)
    os.chmod(D.PASTA, 0o700)
    trinco = open(os.path.join(D.PASTA, '.coletor.lock'), 'w')
    try:
        fcntl.flock(trinco, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0                                   # já há um a correr
    registar('a começar (pid %d)' % os.getpid())
    apps = D.Apps()
    registar('%d aplicações conhecidas' % len(apps.lista))
    abertos = {}            # app_id -> {'desde': t}
    vistos_fich = {}        # (app_id, caminho) -> t
    tocou = {}              # leitor -> (titulo, url) da última vez
    ultima_limpeza = ultima_batida = 0
    erros = 0
    while True:
        try:
            if len(_FP) > 2000:
                _FP.clear()
            agora = time.time()
            if agora - ultima_limpeza > 3600:
                D.limpar_antigos()
                ultima_limpeza = agora
            if D.em_pausa():
                time.sleep(INTERVALO)
                continue
            apps.recarregar_se_mudou()
            rede = pontos_de_rede()
            atuais = {}
            for pid, (argv, cg) in processos().items():
                a = apps.de_processo(argv, cg)
                if not a or a['id'] in IGNORAR or os.path.basename(argv[0]) in IGNORAR:
                    continue
                atuais.setdefault(a['id'], (a, set()))[1].add(pid)
                for f in ficheiros_dos_argumentos(argv, rede):
                    k = (a['id'], f)
                    if k not in vistos_fich:
                        vistos_fich[k] = agora
                        D.anotar(dict(t=int(agora), tipo='ficheiro', app=a['id'], caminho=f))
            for ident, (a, pids) in atuais.items():
                if ident not in abertos:
                    abertos[ident] = dict(desde=agora)
                    D.anotar(dict(t=int(agora), tipo='abriu', app=ident, nome=a['nome'], icone=a['icone']))
            for ident in list(abertos):
                if ident not in atuais:
                    D.anotar(dict(t=int(agora), tipo='fechou', app=ident))
                    del abertos[ident]
                    for k in [k for k in vistos_fich if k[0] == ident]:
                        del vistos_fich[k]
            for leitor, desk, titulo, artista, url in a_tocar():
                if tocou.get(leitor) != (titulo, url):
                    tocou[leitor] = (titulo, url)
                    D.anotar(dict(t=int(agora), tipo='tocar', leitor=leitor, app=desk, titulo=titulo,
                                  artista=artista, url=url))
            if agora - ultima_batida > 300:           # "ainda abertos": para saber até quando
                D.anotar(dict(t=int(agora), tipo='batida', apps=sorted(abertos)))
                ultima_batida = agora
            erros = 0
        except Exception:
            import traceback
            erros += 1
            if erros <= 5 or erros % 100 == 0:
                registar('erro: ' + traceback.format_exc().replace('\n', ' | '))
        time.sleep(INTERVALO)


if __name__ == '__main__':
    raise SystemExit(main())
