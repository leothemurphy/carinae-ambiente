#!/usr/bin/python3
"""Cérebro: uma casa a fingir (HOME) com um dia de uso: Chrome com sites, LibreOffice com planilhas,
terminal com duas janelas, ficheiros abertos com duplo clique. Uso: fixtures.py PASTA_HOME"""
import json, os, sqlite3, sys, time
H = sys.argv[1]
agora = int(time.time())
os.makedirs(H + '/.local/share/applications', exist_ok=True)
for ident, nome, exe, icone in (('google-chrome', 'Google Chrome', '/usr/bin/google-chrome-stable %U', 'google-chrome'),
                                ('libreoffice-calc', 'LibreOffice Calc', 'libreoffice --calc %U', 'libreoffice-calc'),
                                ('carinae-terminal', 'Terminal', 'carinae-terminal', 'utilities-terminal'),
                                ('carinaeos-arquivos', 'Documentos', 'carinaeos-arquivos %U', 'system-file-manager')):
    open('%s/.local/share/applications/%s.desktop' % (H, ident), 'w').write(
        '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nIcon=%s\n' % (nome, exe, icone))
# o caso do SolidCraft: um script que corre o python3 não pode fazer do python3 o SolidCraft
os.makedirs(H + '/bin', exist_ok=True)
open(H + '/bin/solidcraft', 'w').write('#!/bin/sh\nexec /usr/bin/python3 /opt/solidcraft/main.py "$@"\n')
os.chmod(H + '/bin/solidcraft', 0o755)
open(H + '/.local/share/applications/solidcraft.desktop', 'w').write(
    '[Desktop Entry]\nType=Application\nName=SolidCraft\nExec=%s/bin/solidcraft %%F\nIcon=applications-engineering\n' % H)
open(H + '/.local/share/applications/carinaeos-tube.desktop', 'w').write(
    '[Desktop Entry]\nType=Application\nName=Carinae Tube\nExec=carinaeos-tube\nIcon=carinaeos-tube\n')
# as apps web: Claude (app do Chrome, PWA) e ChatGPT (site numa janela própria, da Órbita)
open(H + '/.local/share/applications/chrome-fmpnliohjhemenmnlpbfagaolkdacoja-Default.desktop', 'w').write(
    '[Desktop Entry]\nType=Application\nName=Claude\nExec=/opt/google/chrome/google-chrome --profile-directory=Default '
    '--app-id=fmpnliohjhemenmnlpbfagaolkdacoja\nIcon=chrome-fmpnliohjhemenmnlpbfagaolkdacoja-Default\n'
    'StartupWMClass=crx_fmpnliohjhemenmnlpbfagaolkdacoja\n')
open(H + '/.local/share/applications/carinae-site-chatgpt.desktop', 'w').write(
    '[Desktop Entry]\nType=Application\nName=ChatGPT\nExec=google-chrome --app="https://chatgpt.com/"\n'
    'Icon=internet-web-browser\nX-CarinaeOS-Site=https://chatgpt.com/\n')
R = H + '/.local/share/carinaeos/cerebro'
os.makedirs(R, exist_ok=True)
ev = []
def e(t, **k): ev.append(dict(t=agora - t, **k))
e(5400, tipo='abriu', app='google-chrome', nome='Google Chrome', icone='google-chrome')
e(5000, tipo='abriu', app='libreoffice-calc', nome='LibreOffice Calc', icone='libreoffice-calc')
os.makedirs(H + '/Documentos', exist_ok=True)
for n in ('Orçamento 2027.ods', 'Contas da casa.xlsx'):
    open(H + '/Documentos/' + n, 'w').write('x')
e(4990, tipo='ficheiro', app='libreoffice-calc', caminho=H + '/Documentos/Orçamento 2027.ods')
e(3000, tipo='fechou', app='libreoffice-calc')
e(2400, tipo='abriu', app='carinae-terminal', nome='Terminal', icone='utilities-terminal')
e(900, tipo='tocar', leitor='Carinae Tube', app='carinaeos-tube', titulo='Como montar um PC gamer em 2026', artista='Canal do Zé', url='')
e(600, tipo='tocar', leitor='Carinae Tube', app='carinaeos-tube', titulo='Lo-fi para trabalhar', artista='Lofi Girl', url='')
e(300, tipo='batida', apps=['carinae-terminal', 'google-chrome'])
open(R + '/eventos.jsonl', 'w').write(''.join(json.dumps(x, ensure_ascii=False) + '\n' for x in ev))
term = [(2300, 111, '/usr/bin/carinae-terminal', H + '/Documentos', 'ls -la'),
        (2200, 111, '/usr/bin/carinae-terminal', H + '/Documentos', 'git status'),
        (2100, 222, '/usr/bin/carinae-terminal', '/etc', 'sudo apt update'),
        (1900, 111, '/usr/bin/carinae-terminal', H + '/Documentos', 'python3 contas.py --mes 12'),
        (1800, 222, '/usr/bin/carinae-terminal', '/etc', 'cat fstab')]
open(R + '/terminal.tsv', 'w').write(''.join('%d\t%d\t%s\t%s\t%s\n' % (agora - t, j, te, p, c) for t, j, te, p, c in term))
open(R + '/abertos.tsv', 'w').write('%d\t%s\n%d\t%s\n' % (agora - 4000, H + '/Documentos/Contas da casa.xlsx',
                                                          agora - 600, 'https://www.youtube.com/watch?v=abc'))
d = H + '/.config/google-chrome/Default'
os.makedirs(d, exist_ok=True)
con = sqlite3.connect(d + '/History')
con.execute('CREATE TABLE urls(id INTEGER PRIMARY KEY, url TEXT, title TEXT)')
con.execute('CREATE TABLE visits(id INTEGER PRIMARY KEY, url INTEGER, visit_time INTEGER, transition INTEGER)')
sites = [(5300, 'https://www.google.com/search?q=carinaeos', 'carinaeos - Pesquisa Google'),
         (5200, 'https://github.com/leothemurphy', 'leothemurphy (Leo) · GitHub'),
         (5150, 'https://github.com/leothemurphy/carinae-iso', 'carinae-iso · GitHub'),
         (5100, 'https://github.com/leothemurphy/carinae-iso/releases', 'Releases · carinae-iso'),
         (4800, 'https://www.cgd.pt/Particulares/Pages/Particulares_v2.aspx', 'Caixa Geral de Depósitos'),
         (1200, 'https://www.youtube.com/', 'YouTube'),
         (1100, 'https://www.youtube.com/watch?v=xyz', 'Como montar um PC - YouTube'),
         (1000, 'https://claude.ai/chat/1a2b', 'Ajuda com o CarinaeOS - Claude'),
         (950, 'https://claude.ai/chat/3c4d', 'Ícones novos - Claude'),
         (800, 'https://chatgpt.com/c/99', 'Receita de bacalhau - ChatGPT')]
for i, (t, u, ti) in enumerate(sites, 1):
    con.execute('INSERT INTO urls VALUES (?,?,?)', (i, u, ti))
    con.execute('INSERT INTO visits(url, visit_time, transition) VALUES (?,?,?)',
                (i, (agora - t + 11644473600) * 1000000, 0x20000000 | 1))
con.commit(); con.close()
x = '''<?xml version="1.0" encoding="UTF-8"?>
<xbel version="1.0" xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks">
<bookmark href="file://%s/Documentos/Contas%%20da%%20casa.xlsx" added="2026-01-01T00:00:00Z" modified="%s" visited="%s">
<info><metadata owner="http://freedesktop.org"><bookmark:applications>
<bookmark:application name="LibreOffice Calc" exec="&apos;libreoffice --calc %%u&apos;" modified="%s" count="3"/>
</bookmark:applications></metadata></info></bookmark>
<bookmark href="file://%s/Documentos/peca.3mf" added="2026-01-01T00:00:00Z" modified="%s" visited="%s">
<info><metadata owner="http://freedesktop.org"><bookmark:applications>
<bookmark:application name="python3" exec="&apos;python3 %%u&apos;" modified="%s" count="1"/>
</bookmark:applications></metadata></info></bookmark></xbel>''' % (((H,) + (time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime(agora - 4500)),) * 3) * 2)
open(H + '/.local/share/recently-used.xbel', 'w').write(x)
print('casa a fingir pronta:', H)
