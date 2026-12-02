#!/usr/bin/python3
"""CarinaeOS — Rasto: o coletor. Corre em fundo com a sessão (X11 e Wayland) e anota, a cada 20 s,
que aplicações estão abertas e que ficheiros elas abriram. Gasta quase nada: só lê /proc.

  carinaeos-rasto --coletor     (arranca sozinho com a sessão; só corre um de cada vez)

Grava em ~/.local/share/carinaeos/rasto/eventos.jsonl (só no seu computador; nada sai daqui).
Guarda no máximo 72 horas. Em pausa (Rasto › Pausar) não anota nada.
"""
import fcntl
import os
import time

import dados as D

INTERVALO = int(os.environ.get('RASTO_INTERVALO', '20'))
IGNORAR = {'carinaeos-rasto', 'aurora', 'aurora-wl', 'gravidade', 'gravidade-wl', 'carinae-shell',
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


def ficheiros_dos_argumentos(argv):
    """Os ficheiros que um programa recebeu ao abrir (ex.: libreoffice planilha.xlsx)."""
    r = []
    for a in argv[1:]:
        if a.startswith('file://'):
            a = D.de_uri(a)
        if a.startswith('/') and not a.startswith(('/proc', '/dev', '/sys', '/tmp', '/run/user')) and \
                os.path.isfile(a) and not a.endswith(('.so', '.py', '.desktop', '.jar', '.asar')) and '/.' not in a:
            r.append(a)
    return r[:5]


def main():
    os.makedirs(D.PASTA, exist_ok=True)
    os.chmod(D.PASTA, 0o700)
    trinco = open(os.path.join(D.PASTA, '.coletor.lock'), 'w')
    try:
        fcntl.flock(trinco, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0                                   # já há um a correr
    apps = D.Apps()
    abertos = {}            # app_id -> {'desde': t, 'pids': set}
    vistos_fich = {}        # (app_id, caminho) -> t
    ultima_limpeza = ultima_batida = 0
    while True:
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
        atuais = {}
        for pid, (argv, cg) in processos().items():
            a = apps.de_processo(argv, cg)
            if not a or a['id'] in IGNORAR or os.path.basename(argv[0]) in IGNORAR:
                continue
            atuais.setdefault(a['id'], (a, set()))[1].add(pid)
            for f in ficheiros_dos_argumentos(argv):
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
        if agora - ultima_batida > 300:           # "ainda abertos": para saber até quando, se o PC se desligar
            D.anotar(dict(t=int(agora), tipo='batida', apps=sorted(abertos)))
            ultima_batida = agora
        time.sleep(INTERVALO)


if __name__ == '__main__':
    raise SystemExit(main())
