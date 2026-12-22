#!/usr/bin/env python3
"""CarinaeOS — copia para dados/ os ficheiros do ambiente TAL COMO ESTÃO no PC de referência (a pasta sistema/
do carinae-iso, tirada do PC pela varredura): QML, Python, ícones, temas, papéis de parede, sessões…
Ficam de fora: os programas compilados (vêm de fonte/, compilados para cada distribuição) e o que é só do
Debian/da ISO (apt, instalador, PAM do Debian, arranque).
    python3 ferramentas/dados.py /caminho/carinae-iso/sistema
"""
import os, re, shutil, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
DEST = os.path.join(os.path.dirname(AQUI), 'dados')
FORA = [r'^etc/(apt|calamares|default|ssh|security|polkit-1/rules\.d|fail2ban|chromium|opt|firefox|issue|lsb-release|motd|X11|NetworkManager|sysctl\.d|systemd/(coredump|zram)|sddm\.conf$|sddm\.conf\.d)',
        r'^etc/pam\.d/(?!carinae-bloqueio$)', r'^usr/lib/live/', r'^usr/share/images/', r'^usr/share/desktop-base/',
        r'^usr/share/icons/(breeze|breeze-dark|vendor|default)/', r'^usr/lib/(modules-load|sysctl|tmpfiles)\.d/',
        r'^usr/share/carinaeos/sessoes-escondidas\.txt$', r'^usr/share/xsessions/(?!carinae\.desktop)',
        r'^usr/share/wayland-sessions/(?!carinaeos-wayland\.desktop)',
        r'^etc/xdg/(mimeapps\.list|kdeglobals|Kvantum/)']


def elf(p):
    try:
        with open(p, 'rb') as f:
            return f.read(4) == b'\x7fELF'
    except OSError:
        return False


def main():
    sis = sys.argv[1]
    if os.path.isdir(DEST):
        shutil.rmtree(DEST)
    n = 0
    for d, ds, fs in os.walk(sis):
        for nome in fs:
            o = os.path.join(d, nome)
            rel = os.path.relpath(o, sis)
            if any(re.search(r, rel) for r in FORA):
                continue
            if not os.path.islink(o) and elf(o) and not rel.startswith('opt/'):
                continue
            alvo = os.path.join(DEST, rel)
            os.makedirs(os.path.dirname(alvo), exist_ok=True)
            if os.path.islink(o):
                os.symlink(os.readlink(o), alvo)
            else:
                shutil.copy2(o, alvo)
            n += 1
    # as pastas do CarinaeOS (cinza e roxo) por omissão no tema CarinaeOS, mesmo que o PC de referência esteja
    # com as azuis (Configurações › Aparência › Pastas troca; ver /usr/lib/carinaeos/pastas)
    novas = os.path.join(DEST, 'usr/share/carinaeos/pastas')
    places = os.path.join(DEST, 'usr/share/icons/CarinaeOS/scalable/places')
    if os.path.isdir(novas):
        os.makedirs(places, exist_ok=True)
        for nome in sorted(os.listdir(novas)):
            if nome.endswith('.svg') and not os.path.lexists(os.path.join(places, nome)):
                shutil.copy2(os.path.join(novas, nome), os.path.join(places, nome))
                n += 1
    print('dados/: %d ficheiros' % n)


main()
