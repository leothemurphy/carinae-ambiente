#!/usr/bin/python3
"""CarinaeOS — Cérebro: lê tudo o que ficou anotado e monta a árvore (aplicação → sites / ficheiros /
janelas do terminal → páginas / comandos). Usado pelo coletor (para gravar) e pela janela (para mostrar).

Fontes (todas no seu computador; nada sai daqui):
  ~/.local/share/carinaeos/cerebro/eventos.jsonl   aplicações abertas/fechadas e ficheiros que receberam
  ~/.local/share/carinaeos/cerebro/terminal.tsv    comandos do terminal, com hora e pasta (por janela/aba)
  ~/.local/share/carinaeos/cerebro/abertos.tsv     o que se abriu com duplo clique (xdg-open)
  ~/.local/share/recently-used.xbel              os documentos que as aplicações abriram e editaram
  o histórico dos navegadores (Chrome, Chromium, Brave, Edge, Vivaldi, Opera, Firefox), só lido
"""
import configparser
import glob
import json
import os
import re
import shutil
import sqlite3
import tempfile
import time
import unicodedata
import urllib.parse

CASA = os.path.expanduser('~')
PASTA = os.path.join(CASA, '.local/share/carinaeos/cerebro')
EVENTOS = os.path.join(PASTA, 'eventos.jsonl')
TERMINAL = os.path.join(PASTA, 'terminal.tsv')
ABERTOS = os.path.join(PASTA, 'abertos.tsv')
CONFIG = os.path.join(CASA, '.config/carinaeos/cerebro.json')
PAUSA = os.path.join(CASA, '.config/carinaeos/cerebro-pausa')
MAX_HORAS = 72
INTERVALO_BLOCO = 30 * 60        # mais de 30 min sem nada: começa outro bloco na árvore


# ------------------------------------------------------------------ gravar
def em_pausa():
    return os.path.exists(PAUSA)


def anotar(ev):
    os.makedirs(PASTA, exist_ok=True)
    fd = os.open(EVENTOS, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o600)
    with os.fdopen(fd, 'a', encoding='utf-8') as f:
        f.write(json.dumps(ev, ensure_ascii=False) + '\n')


def limpar_antigos(horas=MAX_HORAS):
    """Esquece o que tem mais de 72 horas (reescreve os ficheiros só com o resto)."""
    limite = time.time() - horas * 3600
    for f, tempo in ((EVENTOS, lambda l: json.loads(l)['t']), (TERMINAL, lambda l: int(l.split('\t', 1)[0])),
                     (ABERTOS, lambda l: int(l.split('\t', 1)[0]))):
        try:
            linhas = open(f, encoding='utf-8', errors='replace').read().splitlines()
        except OSError:
            continue
        fica = []
        for l in linhas:
            try:
                if tempo(l) >= limite:
                    fica.append(l)
            except (ValueError, KeyError, IndexError):
                pass
        if len(fica) != len(linhas):
            tmp = f + '.tmp'
            fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
            with os.fdopen(fd, 'w', encoding='utf-8') as x:
                x.write(''.join(l + '\n' for l in fica))
            os.replace(tmp, f)


def apagar_tudo():
    for f in (EVENTOS, TERMINAL, ABERTOS):
        try:
            os.remove(f)
        except OSError:
            pass


def horas_escolhidas():
    try:
        h = int(json.load(open(CONFIG)).get('horas', 24))
    except (OSError, ValueError, AttributeError):
        h = 24
    return h if h in (12, 24, 48, 72) else 24


def gravar_horas(h):
    os.makedirs(os.path.dirname(CONFIG), exist_ok=True)
    try:
        d = json.load(open(CONFIG))
    except (OSError, ValueError):
        d = {}
    d['horas'] = int(h)
    json.dump(d, open(CONFIG, 'w'))


# ------------------------------------------------------------------ aplicações (.desktop)
def norm(t):
    t = ''.join(c for c in unicodedata.normalize('NFD', (t or '').lower()) if unicodedata.category(c) != 'Mn')
    return ' '.join(re.sub(r'[^a-z0-9]+', ' ', t).split())


def de_uri(u):
    return urllib.parse.unquote(urllib.parse.urlparse(u).path)


PASTAS_APPS = ['/usr/share/applications', '/usr/local/share/applications', '~/.local/share/applications',
               '/var/lib/flatpak/exports/share/applications', '~/.local/share/flatpak/exports/share/applications']
PASTAS_COMUNS = {'/usr/bin', '/bin', '/usr/local/bin', '/usr/sbin', '/sbin', '/usr/games', '/usr/lib', '/usr/libexec',
                 '/usr/lib/x86_64-linux-gnu', '/opt', '/usr/share', '/usr/local/share'}
INTERPRETES = {'python3', 'python', 'sh', 'bash', 'dash', 'env', 'perl', 'java', 'node', 'gjs', 'ruby'}
# programas que muitas aplicações usam por dentro: nunca identificam uma aplicação (antes, um script do
# SolidCraft com "exec /usr/bin/python3" fazia de qualquer coisa do python o SolidCraft)
COMUNS = INTERPRETES | {'xdg-open', 'gio', 'flatpak', 'bwrap', 'pkexec', 'sudo', 'nohup', 'setsid', 'exec', 'electron',
                        'zypak-wrapper', 'zypak-wrapper.sh', 'appimagelauncher', 'gtk-launch', 'dbus-launch',
                        'systemd-run', 'snap', 'wine', 'mono', 'qemu', 'cat', 'true', 'false', 'test', 'echo'}


class Apps:
    def __init__(self):
        self.lista, self._marca = [], None
        self.recarregar_se_mudou()

    def _marca_atual(self):
        m = []
        for d in PASTAS_APPS:
            try:
                m.append(os.path.getmtime(os.path.expanduser(d)))
            except OSError:
                m.append(0)
        return tuple(m)

    def recarregar_se_mudou(self):
        m = self._marca_atual()
        if m == self._marca:
            return
        self._marca = m
        self.por_exec, self.por_pasta, self.por_flatpak, self.por_nome, self.por_id = {}, {}, {}, {}, {}
        self.por_appid, self.por_site, self.webapps = {}, {}, []      # sites e apps web (Claude, ChatGPT…)
        self.lista = []
        vistos = set()
        for d in PASTAS_APPS:
            for f in sorted(glob.glob(os.path.join(os.path.expanduser(d), '*.desktop'))):
                ident = os.path.basename(f)[:-8]
                if ident in vistos:
                    continue
                vistos.add(ident)
                self._ler(f, ident)

    def _ler(self, f, ident):
        c = configparser.RawConfigParser(strict=False, interpolation=None)
        try:
            c.read(f, encoding='utf-8')
            e = c['Desktop Entry']
        except Exception:
            return
        if e.get('Type', 'Application') != 'Application' or e.get('NoDisplay', 'false').lower() == 'true':
            return
        nome = e.get('Name[pt_PT]') or e.get('Name[pt_BR]') or e.get('Name[pt]') or e.get('Name', ident)
        a = dict(id=ident, nome=nome, icone=e.get('Icon', '') or 'application-x-executable', desktop=f)
        self.lista.append(a)
        self.por_id[ident] = a
        self.por_nome.setdefault(norm(nome), a)
        self.por_nome.setdefault(norm(e.get('Name', '')), a)
        ex = e.get('Exec', '')
        # um site numa janela própria ou uma app web do Chrome (PWA): o que mostra é o que se visitou nele
        m_id = re.search(r'--app-id=([a-z]{32})', ex)
        m_url = re.search(r'--app=\"?(https?://[^"\s]+)', ex)
        site = e.get('X-CarinaeOS-Site') or (m_url.group(1) if m_url else '')
        if m_id or site:
            a['web'] = True
            if m_id:
                self.por_appid[m_id.group(1)] = a
            if site:
                h = urllib.parse.urlparse(site).hostname or ''
                self.por_site[h[4:] if h.startswith('www.') else h] = a
            self.webapps.append(a)
            return
        if e.get('StartupWMClass'):
            wm = e['StartupWMClass']
            if wm.startswith('crx_'):
                self.por_appid[wm[4:]] = a
                a['web'] = True
                self.webapps.append(a)
                return
            self.por_exec.setdefault(wm.lower(), a)
        partes = re.findall(r'"[^"]*"|\S+', ex)
        partes = [p.strip('"') for p in partes if not p.startswith('%')]
        while partes and (partes[0] == 'env' or '=' in partes[0].split('/')[-1]):
            partes.pop(0)
        if not partes:
            return
        if os.path.basename(partes[0]) == 'flatpak' and 'run' in partes:
            ids = [p for p in partes[partes.index('run') + 1:] if not p.startswith('-')]
            if ids:
                self.por_flatpak.setdefault(ids[0], a)
            return
        if f.startswith(('/var/lib/flatpak', os.path.expanduser('~/.local/share/flatpak'))):
            self.por_flatpak.setdefault(ident, a)
        exe = partes[0]
        if os.path.basename(exe) in COMUNS:                 # ex.: Exec=python3 /opt/app/main.py
            for x in partes[1:]:
                if x.startswith('/'):
                    self.por_exec.setdefault(x, a)
                    break
            return
        caminho = exe if exe.startswith('/') else shutil.which(exe) or ''
        self.por_exec.setdefault(os.path.basename(exe), a)
        if caminho:
            real = os.path.realpath(caminho)
            self.por_exec.setdefault(os.path.basename(real), a)
            pasta = os.path.dirname(real)
            if pasta not in PASTAS_COMUNS:
                ant = self.por_pasta.get(pasta)
                if not ant or len(a['nome']) < len(ant['nome']):
                    self.por_pasta[pasta] = a
            # um script pequeno que corre outro programa (ex.: carinaeos-notas → python3 .../notas.py)
            try:
                if os.path.isfile(real) and os.path.getsize(real) < 20000:
                    txt = open(real, 'rb').read().decode('utf-8', 'ignore')
                    if txt.startswith('#!'):
                        for alvo in re.findall(r'(/[\w./+-]+\.(?:py|sh|js|jar))', txt):
                            self.por_exec.setdefault(alvo, a)
                        for alvo in re.findall(r'exec\s+(?:-a\s+\S+\s+)?"?(/[\w./+-]+)', txt):
                            if os.path.basename(alvo) in COMUNS or re.match(r'python3\.\d+$', os.path.basename(alvo)):
                                continue
                            self.por_exec.setdefault(os.path.basename(alvo), a)
                            p2 = os.path.dirname(os.path.realpath(alvo))
                            if p2 not in PASTAS_COMUNS:
                                self.por_pasta.setdefault(p2, a)
            except OSError:
                pass

    def de_site(self, host, app_id=''):
        """A app web a que pertence uma visita (pelo app_id do Chrome, ou pelo endereço)."""
        if app_id and app_id in self.por_appid:
            return self.por_appid[app_id]
        h = host[4:] if host.startswith('www.') else host
        for s, a in self.por_site.items():
            if h == s or h.endswith('.' + s):
                return a
        # apps web do Chrome sem endereço conhecido: pelo nome (Claude → claude.ai, ChatGPT → chatgpt.com)
        partes = h.split('.')
        for a in self.webapps:
            for w in norm(a['nome']).split():
                if len(w) >= 4 and w in partes:
                    return a
        return None

    def de_processo(self, argv, cgroup=''):
        if any(x.startswith('--type=') for x in argv[1:6]):
            return None          # processos filhos do Chrome/Electron: o principal já conta
        for x in argv[1:]:
            if x.startswith('--app-id='):
                return self.por_appid.get(x[9:])
            if x.startswith('--app='):
                return self.de_site(urllib.parse.urlparse(x[6:].strip('"')).hostname or '')
        m = re.search(r'app-flatpak-([A-Za-z0-9_.-]+?)-\d+\.scope', cgroup or '')
        if m and m.group(1) in self.por_flatpak:
            return self.por_flatpak[m.group(1)]
        exe = argv[0]
        b = os.path.basename(exe)
        if b in INTERPRETES or re.match(r'python3\.\d+$', b):
            for x in argv[1:3]:
                if x.startswith('/') and x in self.por_exec:
                    return self.por_exec[x]
            return None
        if b in self.por_exec:
            return self.por_exec[b]
        if exe.startswith('/'):
            p = os.path.dirname(exe)
            while p and p not in PASTAS_COMUNS and p != '/':
                if p in self.por_pasta:
                    return self.por_pasta[p]
                p = os.path.dirname(p)
        return None

    def de_nome(self, nome):
        n = (nome or '').strip()
        if not n or n.lower() in COMUNS:
            return None
        return self.por_nome.get(norm(n)) or self.por_exec.get(n.lower())


# ------------------------------------------------------------------ ler as fontes
def _linhas(f):
    try:
        return open(f, encoding='utf-8', errors='replace').read().splitlines()
    except OSError:
        return []


def ler_eventos(desde):
    r = []
    for l in _linhas(EVENTOS):
        try:
            e = json.loads(l)
        except ValueError:
            continue
        if e.get('t', 0) >= desde:
            r.append(e)
    return r


def ler_terminal(desde):
    """t, janela (pid da shell), terminal (exe), pasta, comando."""
    r = []
    for l in _linhas(TERMINAL):
        p = l.split('\t', 4)
        if len(p) == 5 and p[0].isdigit() and int(p[0]) >= desde:
            r.append(dict(t=int(p[0]), janela=p[1], terminal=p[2], pasta=p[3], cmd=p[4]))
    return r


def ler_abertos(desde):
    r = []
    for l in _linhas(ABERTOS):
        p = l.split('\t', 1)
        if len(p) == 2 and p[0].isdigit() and int(p[0]) >= desde:
            r.append(dict(t=int(p[0]), alvo=p[1]))
    return r


def ler_documentos(desde):
    """recently-used.xbel: cada (ficheiro, aplicação) com a última vez que essa aplicação o usou."""
    import xml.etree.ElementTree as ET
    f = os.path.join(CASA, '.local/share/recently-used.xbel')
    try:
        raiz = ET.parse(f).getroot()
    except Exception:
        return []
    r = []
    ns = '{http://www.freedesktop.org/standards/desktop-bookmarks}'
    for b in raiz.iter('bookmark'):
        href = b.get('href') or ''
        if not href.startswith('file://'):
            continue
        caminho = de_uri(href)
        for ap in b.iter(ns + 'application'):
            t = _iso(ap.get('modified') or b.get('modified') or '')
            if t and t >= desde:
                r.append(dict(t=t, caminho=caminho, app=ap.get('name') or '', exec=ap.get('exec') or '',
                              vezes=int(ap.get('count') or 1)))
    return r


def _iso(s):
    try:
        import datetime as dt
        return int(dt.datetime.strptime(s[:19], '%Y-%m-%dT%H:%M:%S').replace(tzinfo=dt.timezone.utc).timestamp())
    except ValueError:
        return 0


NAVEGADORES = [
    # (nome, executáveis/ids que o identificam, ficheiros do histórico)
    ('Google Chrome', ['google-chrome', 'google-chrome-stable', 'chrome', 'com.google.Chrome'],
     ['~/.config/google-chrome/*/History', '~/.var/app/com.google.Chrome/config/google-chrome/*/History']),
    ('Chromium', ['chromium', 'chromium-browser', 'org.chromium.Chromium'],
     ['~/.config/chromium/*/History', '~/.var/app/org.chromium.Chromium/config/chromium/*/History']),
    ('Brave', ['brave-browser', 'brave', 'com.brave.Browser'],
     ['~/.config/BraveSoftware/Brave-Browser/*/History', '~/.var/app/com.brave.Browser/config/BraveSoftware/Brave-Browser/*/History']),
    ('Microsoft Edge', ['microsoft-edge', 'microsoft-edge-stable', 'msedge', 'com.microsoft.Edge'],
     ['~/.config/microsoft-edge/*/History', '~/.var/app/com.microsoft.Edge/config/microsoft-edge/*/History']),
    ('Vivaldi', ['vivaldi', 'vivaldi-stable', 'com.vivaldi.Vivaldi'], ['~/.config/vivaldi/*/History']),
    ('Opera', ['opera', 'com.opera.Opera'], ['~/.config/opera/History']),
    ('Carinae Tube', ['carinaeos-tube'], ['~/.local/share/carinaeos/tube/*/History']),
    ('Firefox', ['firefox', 'firefox-esr', 'org.mozilla.firefox'],
     ['~/.mozilla/firefox/*/places.sqlite', '~/.var/app/org.mozilla.firefox/.mozilla/firefox/*/places.sqlite']),
]


def _copia_sqlite(f):
    """Os navegadores trancam o histórico enquanto estão abertos: lê-se uma cópia (com o -wal)."""
    d = tempfile.mkdtemp(prefix='cerebro-')
    destino = os.path.join(d, 'h.sqlite')
    shutil.copy2(f, destino)
    for ext in ('-wal', '-shm'):
        if os.path.exists(f + ext):
            shutil.copy2(f + ext, destino + ext)
    return d, destino


def ler_navegadores(desde):
    """[(nome, chaves, [visitas {t, url, titulo}])]"""
    r = []
    for nome, chaves, padroes in NAVEGADORES:
        visitas = []
        for padrao in padroes:
            for f in glob.glob(os.path.expanduser(padrao)):
                d = None
                try:
                    d, copia = _copia_sqlite(f)
                    con = sqlite3.connect('file:%s?mode=ro' % copia, uri=True)
                    if f.endswith('places.sqlite'):
                        q = ('SELECT v.visit_date/1000000, p.url, p.title, '' FROM moz_historyvisits v '
                             'JOIN moz_places p ON p.id = v.place_id WHERE v.visit_date >= ? '
                             'AND v.visit_type NOT IN (5, 6, 9) ORDER BY v.visit_date')
                        linhas = con.execute(q, (desde * 1000000,)).fetchall()
                    else:
                        # tempo do Chrome: microssegundos desde 1601; só o fim das cadeias de redirecionamento
                        cols = [r[1] for r in con.execute('PRAGMA table_info(visits)')]
                        q = ('SELECT v.visit_time/1000000 - 11644473600, u.url, u.title, %s FROM visits v '
                             'JOIN urls u ON u.id = v.url WHERE v.visit_time >= ? '
                             'AND (v.transition & 536870912) != 0 ORDER BY v.visit_time') % (
                                 'v.app_id' if 'app_id' in cols else "''")
                        linhas = con.execute(q, ((desde + 11644473600) * 1000000,)).fetchall()
                    con.close()
                    for t, url, titulo, app_id in linhas:
                        if url and url.startswith(('http://', 'https://', 'file://')):
                            visitas.append(dict(t=int(t), url=url, titulo=(titulo or '').strip(), app_id=app_id or ''))
                except Exception:
                    pass
                finally:
                    if d:
                        shutil.rmtree(d, ignore_errors=True)
        if visitas:
            visitas.sort(key=lambda v: v['t'])
            limpas = []
            for v in visitas:            # a mesma página duas vezes seguidas (recarregar) conta uma
                if limpas and limpas[-1]['url'] == v['url'] and v['t'] - limpas[-1]['t'] < 300:
                    continue
                limpas.append(v)
            r.append((nome, chaves, limpas))
    return r


# ------------------------------------------------------------------ montar a árvore
EXT_ICONE = {'.pdf': 'application-pdf', '.jpg': 'image-jpeg', '.jpeg': 'image-jpeg', '.png': 'image-png',
             '.gif': 'image-gif', '.webp': 'image-x-generic', '.svg': 'image-svg+xml', '.mp3': 'audio-mpeg',
             '.ogg': 'audio-x-generic', '.flac': 'audio-x-generic', '.mp4': 'video-mp4', '.mkv': 'video-x-generic',
             '.webm': 'video-x-generic', '.doc': 'x-office-document', '.docx': 'x-office-document',
             '.odt': 'x-office-document', '.txt': 'text-plain', '.md': 'text-x-generic',
             '.xls': 'x-office-spreadsheet', '.xlsx': 'x-office-spreadsheet', '.ods': 'x-office-spreadsheet',
             '.csv': 'x-office-spreadsheet', '.ppt': 'x-office-presentation', '.pptx': 'x-office-presentation',
             '.odp': 'x-office-presentation', '.zip': 'package-x-generic', '.tar': 'package-x-generic',
             '.gz': 'package-x-generic', '.deb': 'application-x-deb', '.iso': 'application-x-cd-image',
             '.py': 'text-x-python', '.sh': 'text-x-script', '.html': 'text-html', '.3mf': 'application-x-object'}


def icone_ficheiro(p):
    if os.path.isdir(p):
        return 'folder'
    return EXT_ICONE.get(os.path.splitext(p)[1].lower(), 'text-x-generic')


def onde(p):
    d = os.path.dirname(p)
    m = re.match(r'^/run/user/\d+/gvfs/([a-z]+)-share:server=([^,/]+)(?:,share=([^,/]+))?[^/]*(.*)$', d)
    if m:
        return ' › '.join(['Rede', m.group(2)] + ([m.group(3)] if m.group(3) else []) + [x for x in m.group(4).split('/') if x])
    return '~' + d[len(CASA):] if d == CASA or d.startswith(CASA + '/') else d


def dominio(url):
    h = urllib.parse.urlparse(url).hostname or url
    return h[4:] if h.startswith('www.') else h


def _hora(t):
    return time.strftime('%H:%M', time.localtime(t))


def _cmd_curto(c):
    return c if len(c) <= 140 else c[:137] + '…'


def arvore(horas=24, agora=None, apps=None, recentes_primeiro=True):
    """A lista de blocos (os mais recentes primeiro). Cada bloco: uma aplicação durante um período."""
    agora = agora or time.time()
    desde = int(agora - horas * 3600)
    apps = apps or Apps()
    atividade = {}      # app_id -> {'app': a, 'intervalos': [(ini, fim)], 'itens': [item]}

    def reg(a, ini, fim=None, item=None):
        x = atividade.setdefault(a['id'], dict(app=a, intervalos=[], itens=[]))
        x['intervalos'].append((ini, fim if fim is not None else ini))
        if item:
            x['itens'].append(item)

    def app_ou_falso(ident, nome, icone):
        return apps.por_id.get(ident) or dict(id=ident, nome=nome or ident, icone=icone or 'application-x-executable',
                                              desktop='')

    # 1. aplicações abertas (o coletor)
    abertas, ultimo = {}, 0
    for e in ler_eventos(desde - 24 * 3600):           # um dia antes: para apanhar o que já estava aberto
        t = e['t']
        ultimo = max(ultimo, t)
        if e['tipo'] == 'abriu':
            if e['app'] in abertas:                    # o coletor recomeçou: fecha o anterior onde foi visto
                a, ini, visto = abertas.pop(e['app'])
                reg(a, ini, visto)
            abertas[e['app']] = (app_ou_falso(e['app'], e.get('nome'), e.get('icone')), t, t)
        elif e['tipo'] == 'fechou' and e['app'] in abertas:
            a, ini, _ = abertas.pop(e['app'])
            reg(a, ini, t)
        elif e['tipo'] == 'batida':
            for ident in e.get('apps', []):
                if ident in abertas:
                    a, ini, _ = abertas[ident]
                    abertas[ident] = (a, ini, t)
        elif e['tipo'] == 'tocar':
            a = apps.por_id.get(e.get('app', '')) or apps.de_nome(e.get('leitor', '')) or \
                dict(id='leitor:' + norm(e.get('leitor', '')), nome=e.get('leitor') or 'A tocar',
                     icone='multimedia-player', desktop='')
            sub = ' · '.join(x for x in (e.get('artista', ''), e.get('url', '')) if x)
            reg(a, t, item=dict(t=t, tipo='media', titulo=e.get('titulo') or 'Sem título', sub=sub or 'A tocar',
                                icone='media-playback-start', alvo=e.get('url', ''), app=a.get('desktop', '')))
        elif e['tipo'] == 'ficheiro':
            a = app_ou_falso(e['app'], '', '')
            reg(a, t, item=dict(t=t, tipo='ficheiro', titulo=os.path.basename(e['caminho']), sub=onde(e['caminho']),
                                icone=icone_ficheiro(e['caminho']), alvo=e['caminho'], app=a.get('desktop', '')))
    coletor_vivo = agora - ultimo < 400
    for a, ini, visto in abertas.values():
        reg(a, ini, agora if coletor_vivo else visto)

    # 2. documentos abertos/editados pelas aplicações
    for d in ler_documentos(desde):
        prog = d['exec'].strip().strip("'\"").split()[:1]
        a = apps.de_nome(d['app']) or (apps.de_processo(prog) if prog and prog[0] not in COMUNS else None)
        if not a and (not d['app'] or d['app'].lower() in COMUNS or re.match(r'python3\.\d+$', d['app'].lower())):
            a = dict(id='outros-ficheiros', nome='Outros ficheiros abertos', icone='document-open', desktop='')
        elif not a:
            a = dict(id='app:' + norm(d['app']), nome=d['app'], icone='document-open', desktop='')
        reg(a, d['t'], item=dict(t=d['t'], tipo='ficheiro', titulo=os.path.basename(d['caminho']),
                                 sub=onde(d['caminho']) + (' · %d vezes' % d['vezes'] if d['vezes'] > 1 else ''),
                                 icone=icone_ficheiro(d['caminho']), alvo=d['caminho'], app=a.get('desktop', '')))

    # 3. o que se abriu com duplo clique (no Documentos, na Nebulosa, ...)
    docs = dict(id='abertos', nome='Abertos com duplo clique', icone='document-open', desktop='')
    for o in ler_abertos(desde):
        alvo = o['alvo']
        if alvo.startswith('file://'):
            alvo = de_uri(alvo)
        if alvo.startswith(('http://', 'https://')):
            item = dict(t=o['t'], tipo='site', titulo=dominio(alvo), sub=alvo, icone='', alvo=alvo, app='')
        else:
            item = dict(t=o['t'], tipo='ficheiro', titulo=os.path.basename(alvo.rstrip('/')) or alvo, sub=onde(alvo),
                        icone=icone_ficheiro(alvo), alvo=alvo, app='')
        reg(docs, o['t'], item=item)

    # 4. sites (histórico dos navegadores)
    for nome, chaves, visitas in ler_navegadores(desde):
        a = None
        for k in chaves:
            a = apps.por_exec.get(k) or apps.por_flatpak.get(k) or apps.por_id.get(k)
            if a:
                break
        a = a or apps.de_nome(nome) or dict(id='nav:' + norm(nome), nome=nome, icone='internet-web-browser',
                                             desktop='')
        for v in visitas:
            dono = apps.de_site(dominio(v['url']), v.get('app_id', '')) or a     # Claude, ChatGPT… têm o deles
            reg(dono, v['t'], item=dict(t=v['t'], tipo='site', titulo=v['titulo'] or dominio(v['url']), sub=v['url'],
                                        icone='', alvo=v['url'], app=dono.get('desktop', ''), dominio=dominio(v['url'])))

    # 5. terminal: comandos por janela/aba
    for c in ler_terminal(desde):
        a = apps.de_processo([c['terminal']]) if c['terminal'] else None
        a = a or apps.por_id.get('carinae-terminal') or dict(id='terminal', nome='Terminal',
                                                             icone='utilities-terminal', desktop='')
        reg(a, c['t'], item=dict(t=c['t'], tipo='comando', titulo=_cmd_curto(c['cmd']), sub=onde(c['pasta'] + '/x'),
                                 icone='utilities-terminal', alvo=c['cmd'], pasta=c['pasta'], janela=c['janela'],
                                 app=a.get('desktop', '')))

    # 6. blocos: cada aplicação partida em períodos (mais de 30 min parada = outro bloco)
    blocos = []
    for x in atividade.values():
        ints = sorted((max(i, desde), max(f, i)) for i, f in x['intervalos'] if f >= desde)
        if not ints:
            continue
        juntos = [list(ints[0])]
        for i, f in ints[1:]:
            if i - juntos[-1][1] <= INTERVALO_BLOCO:
                juntos[-1][1] = max(juntos[-1][1], f)
            else:
                juntos.append([i, f])
        itens = sorted((it for it in x['itens'] if it['t'] >= desde), key=lambda it: it['t'])
        for ini, fim in juntos:
            meus = [it for it in itens if ini <= it['t'] <= fim]
            blocos.append(_bloco(x['app'], ini, fim, meus))
    blocos.sort(key=lambda b: (-b['t'] if recentes_primeiro else b['t']))
    return blocos


def _bloco(a, ini, fim, itens):
    filhos = []
    sites = [i for i in itens if i['tipo'] == 'site']
    cmds = [i for i in itens if i['tipo'] == 'comando']
    fich = [i for i in itens if i['tipo'] == 'ficheiro']
    media = [i for i in itens if i['tipo'] == 'media']
    # sites: por domínio (na ordem em que se entrou); um domínio com uma página só fica direto
    por_dom = {}
    for s in sites:
        por_dom.setdefault(s.get('dominio') or dominio(s['alvo']), []).append(s)
    for dom, lst in por_dom.items():
        if len(lst) == 1 or len(por_dom) == 1:
            filhos += [_folha(s) for s in lst]
            continue
        filhos.append(dict(id='%s|%d|%s' % (a['id'], ini, dom), tipo='dominio', titulo=dom,
                           sub='%d páginas · %s–%s' % (len(lst), _hora(lst[0]['t']), _hora(lst[-1]['t'])),
                           hora=_hora(lst[0]['t']), t=lst[0]['t'], icone='', alvo='https://' + dom, app=a.get('desktop', ''),
                           letra=dom[:1].upper(), filhos=[_folha(s) for s in lst]))
    # terminal: uma entrada por janela/aba, com os comandos dentro
    por_jan = {}
    for c in cmds:
        por_jan.setdefault(c['janela'], []).append(c)
    for n, (jan, lst) in enumerate(por_jan.items(), 1):
        filhos.append(dict(id='%s|%d|j%s' % (a['id'], ini, jan), tipo='janela',
                           titulo='Janela %d · %s' % (n, onde(lst[-1]['pasta'] + '/x')),
                           sub='%d comandos · %s–%s' % (len(lst), _hora(lst[0]['t']), _hora(lst[-1]['t'])),
                           hora=_hora(lst[0]['t']), t=lst[0]['t'], icone='utilities-terminal', alvo=lst[-1]['pasta'],
                           app=a.get('desktop', ''), letra='', filhos=[_folha(c) for c in lst]))
    # ficheiros: cada um uma vez (a última)
    ult = {}
    for f in fich:
        ult[f['alvo']] = f
    filhos += [_folha(f) for f in ult.values()]
    filhos += [_folha(m) for m in media]
    filhos.sort(key=lambda f: f['t'])
    partes = []
    pag = ('página', 'páginas') if a.get('web') else ('site', 'sites')
    for n, s1, s2 in ((len(sites),) + pag, (len(ult), 'ficheiro', 'ficheiros'), (len(cmds), 'comando', 'comandos'),
                      (len(media), 'vídeo/música', 'vídeos/músicas')):
        if n:
            partes.append('%d %s' % (n, s1 if n == 1 else s2))
    dur = fim - ini
    quando = _hora(ini) if dur < 60 else '%s–%s' % (_hora(ini), _hora(fim))
    return dict(id='%s|%d' % (a['id'], ini), tipo='app', titulo=a['nome'], icone=a['icone'] or 'application-x-executable',
                sub=' · '.join([quando] + partes), hora=_hora(ini), t=ini, fim=fim, dia=_dia(ini),
                alvo=a.get('desktop', ''), app=a.get('desktop', ''), letra='', filhos=filhos)


def _folha(i):
    return dict(id='%s|%d|%s' % (i['tipo'], i['t'], i['alvo'][:200]), tipo=i['tipo'], titulo=i['titulo'],
                sub=i['sub'], hora=_hora(i['t']), t=i['t'], icone=i['icone'], alvo=i['alvo'], app=i.get('app', ''),
                pasta=i.get('pasta', ''), letra=(i.get('dominio') or dominio(i['alvo']))[:1].upper() if i['tipo'] == 'site' else '',
                filhos=[])


def _dia(t):
    import datetime as dt
    d = dt.date.fromtimestamp(t)
    hoje = dt.date.today()
    if d == hoje:
        return 'Hoje'
    if d == hoje - dt.timedelta(days=1):
        return 'Ontem'
    dias = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo']
    return '%s, %s' % (dias[d.weekday()].capitalize(), d.strftime('%d/%m'))


def filtrar(blocos, texto):
    q = norm(texto)
    if not q:
        return blocos

    def bate(n):
        return q in norm(n['titulo'] + ' ' + n['sub'])

    def podar(n):
        if bate(n):
            return n
        f = [x for x in (podar(c) for c in n['filhos']) if x]
        return dict(n, filhos=f) if f else None
    return [x for x in (podar(b) for b in blocos) if x]
