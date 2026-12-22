#!/bin/bash
# CarinaeOS — o ambiente gráfico do CarinaeOS (sessões X11 e Wayland) em qualquer distribuição:
# Debian, Ubuntu, Fedora, Arch/Manjaro e openSUSE. Num terminal:
#
#   curl -fsSL https://raw.githubusercontent.com/leothemurphy/carinae-ambiente/main/instalar.sh | bash
#
# (ou, com o repositório já descarregado: bash instalar.sh)
# 1) instala o que falta e compila a Gravidade, a Aurora, o Terminal, a senha, o bloqueio e a energia (X11);
# 2) compila a sessão Wayland (Gravidade-wl, Aurora-wl…); se esta distribuição não a conseguir, a X11 fica;
# 3) põe por cima os ficheiros do CarinaeOS TAL COMO ESTÃO no PC de referência (dados/): apps, QML, ícones,
#    lótus, temas, papéis de parede, sessões. O que já existia e for trocado fica com o fim .antes-carinae.
# 4) em Debian e Ubuntu (amd64): as apps Carinae Planilha, Carinae Dossiê e o navegador Avanti, pelos
#    repositórios delas (programas já compilados; recebem as versões novas pelo apt). Sem elas: CARINAE_SEM_APPS=1
# O ambiente que já tem (GNOME, KDE, XFCE…) fica onde está: no ecrã de entrada passam a existir também
# "CarinaeOS (Gravidade)" e "CarinaeOS Wayland".
set -e
REPO=leothemurphy/carinae-ambiente
AQUI=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo "")
if [ ! -d "$AQUI/fonte" ] || [ ! -d "$AQUI/dados" ]; then
    # veio por "curl | bash": descarregar o repositório
    AQUI="$HOME/carinae-ambiente"
    echo "== A descarregar o ambiente do CarinaeOS para $AQUI"
    rm -rf "$AQUI.novo" && mkdir -p "$AQUI.novo"
    curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$AQUI.novo" --strip-components=1
    rm -rf "$AQUI" && mv "$AQUI.novo" "$AQUI"
    exec bash "$AQUI/instalar.sh" "$@" < /dev/tty
fi
S=""; [ "$(id -u)" -eq 0 ] || S=sudo

echo "== 1/4  Sessão X11: dependências e compilação"
( cd "$AQUI/fonte/ambiente" && bash ./instalar-universal.sh )

echo "== 2/4  Sessão Wayland"
if bash "$AQUI/fonte/wayland/instalar-wayland.sh"; then WL=1; else WL=0; echo "  (a sessão Wayland não ficou instalada nesta distribuição; a X11 está pronta)"; fi

echo "== 3/4  Os ficheiros do CarinaeOS (iguais aos do sistema de referência)"
DATA=$(date +%Y%m%d-%H%M%S)
# ficheiros que já existiam e não são do CarinaeOS (ex.: /etc/gtk-3.0/settings.ini) ficam guardados ao lado
( cd "$AQUI/dados" && find . -type f ) | sed 's#^\./#/#' | grep -vE '^/(usr/local/|usr/share/carinaeos/|usr/lib/carinaeos/|usr/share/wallpapers/CarinaeOS-|usr/share/icons/(WhiteSur|CarinaeOS)|usr/share/themes/WhiteSur|opt/carinae-)' \
  | while read -r f; do
      [ -f "$f" ] && ! cmp -s "$f" "$AQUI/dados$f" && $S cp -a "$f" "$f.antes-carinae-$DATA"
    done || true
$S cp -a "$AQUI/dados/." /
[ "$WL" = 1 ] || $S rm -f /usr/share/wayland-sessions/carinaeos-wayland.desktop
# o tema partilhado dos apps também em /usr/local/share/carinaeos/comum (alguns apps procuram-no lá)
[ -e /usr/local/share/carinaeos/comum ] || { $S mkdir -p /usr/local/share/carinaeos; $S ln -s /usr/share/carinaeos/comum /usr/local/share/carinaeos/comum; }
# o ecrã de bloqueio usa o PAM: no Fedora e no Arch é o "system-auth" (não há "common-auth")
if [ ! -f /etc/pam.d/common-auth ] && [ -f /etc/pam.d/carinae-bloqueio ]; then
    printf '%s\n' '# CarinaeOS — ecrã de bloqueio' 'auth include system-auth' 'account include system-auth' | $S tee /etc/pam.d/carinae-bloqueio >/dev/null
fi
# a letra Inter (o nome do pacote muda de distribuição para distribuição)
if   command -v apt-get >/dev/null; then $S apt-get install -y -q fonts-inter fonts-noto-color-emoji >/dev/null 2>&1 || true
elif command -v dnf     >/dev/null; then $S dnf install -y -q rsms-inter-fonts google-noto-color-emoji-fonts >/dev/null 2>&1 || true
elif command -v pacman  >/dev/null; then $S pacman -S --needed --noconfirm inter-font noto-fonts-emoji >/dev/null 2>&1 || true
elif command -v zypper  >/dev/null; then $S zypper -n install google-inter-fonts noto-coloremoji-fonts >/dev/null 2>&1 || true
fi
for t in /usr/share/icons/* /usr/local/share/icons/*; do
    [ -f "$t/index.theme" ] && $S gtk-update-icon-cache -qtf "$t" 2>/dev/null || true
done
$S update-desktop-database -q /usr/share/applications /usr/local/share/applications 2>/dev/null || true
$S fc-cache -f >/dev/null 2>&1 || true
$S ldconfig 2>/dev/null || true
chmod -R a+rX "$AQUI" 2>/dev/null || true

echo "== 4/4  As apps: Carinae Planilha, Carinae Dossiê e Avanti"
AVANTI_DEB=https://github.com/leothemurphy/avanti/raw/main/transferir/avanti_1.0_amd64.deb
if [ "${CARINAE_SEM_APPS:-}" = 1 ]; then
    echo "  (saltado: CARINAE_SEM_APPS=1)"
elif command -v apt-get >/dev/null && [ "$(dpkg --print-architecture 2>/dev/null)" = amd64 ]; then
    command -v gpg >/dev/null || $S apt-get install -y -q gnupg >/dev/null 2>&1 || true
    for a in planilha dossie; do
        if curl -fsSL "https://leothemurphy.github.io/carinae-$a/ligar.sh" | $S bash >/dev/null \
           && $S env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "carinae-$a" >/dev/null; then
            echo "  ok  carinae-$a $(dpkg-query -W -f '${Version}' "carinae-$a")"
        else
            echo "  AVISO: a carinae-$a não ficou instalada (pode tentar depois: sudo apt install carinae-$a)"
        fi
    done
    T=$(mktemp -d)
    if curl -fsSL -o "$T/avanti_amd64.deb" "$AVANTI_DEB" \
       && $S env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$T/avanti_amd64.deb" python3-cryptography >/dev/null; then
        echo "  ok  avanti $(dpkg-query -W -f '${Version}' avanti)"
    else
        echo "  AVISO: o Avanti não ficou instalado (precisa do Python 3.13 e do PySide6 com o WebEngine)"
    fi
    rm -rf "$T"
else
    echo "  (só há pacotes .deb para Debian e Ubuntu de 64 bits: nesta distribuição ficam de fora)"
fi

echo
echo "Pronto. Termine a sessão e, no ecrã de entrada, escolha \"CarinaeOS (Gravidade)\" (X11)$([ "$WL" = 1 ] && echo ' ou "CarinaeOS Wayland"')."
