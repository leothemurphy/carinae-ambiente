#!/bin/bash
# CarinaeOS Wayland — FASE 0: preparar as ferramentas de construção da Gravidade-wl.
# NÃO mexe no ambiente atual (X11): só instala bibliotecas de desenvolvimento e regista as versões.
#   bash ~/carinaeos-correcoes/wayland/preparar.sh
# Resultado: ~/carinaeos-correcoes/wayland/versoes.txt  (mande-o ao Claude)
set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
SAIDA="$AQUI/versoes.txt"
exec > >(tee "$SAIDA") 2>&1
echo "CarinaeOS Wayland — fase 0  ($(date '+%d/%m/%Y %H:%M'))"

# ---- 1. bibliotecas (escolhe a versão do wlroots que existir neste Debian) --------------------------
WLR=""
for v in 0.19 0.18 0.17; do
    apt-cache show "libwlroots-$v-dev" >/dev/null 2>&1 && { WLR="libwlroots-$v-dev"; break; }
done
[ -z "$WLR" ] && apt-cache show libwlroots-dev >/dev/null 2>&1 && WLR=libwlroots-dev
PRECISOS="$WLR libwayland-dev wayland-protocols libxkbcommon-dev libinput-dev libpixman-1-dev libcairo2-dev
  libdrm-dev libudev-dev libseat-dev libxcb1-dev libxcb-xfixes0-dev libxcb-composite0-dev libxcb-icccm4-dev
  libxcb-res0-dev libxcb-ewmh-dev xwayland pkg-config cmake g++ qt6-wayland qt6-wayland-dev qt6-wayland-dev-tools
  qt6-base-private-dev hwdata"
lista=""
for p in $PRECISOS; do
    dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'ok installed' && continue
    apt-cache show "$p" >/dev/null 2>&1 && lista="$lista $p" || echo "  (não existe neste Debian: $p)"
done
if [ -n "$lista" ]; then
    echo "A instalar:$lista"
    sudo apt-get -o DPkg::Lock::Timeout=600 install -y $lista >/dev/null && echo "  ok" || echo "  !! a instalação falhou (veja acima)"
else
    echo "  (já estava tudo instalado)"
fi

# ---- 2. versões ------------------------------------------------------------------------------------
echo
echo "== Versões"
for m in wlroots-0.19 wlroots-0.18 wlroots wayland-server wayland-client wayland-protocols xkbcommon libinput pixman-1 cairo libdrm libseat xwayland Qt6WaylandClient; do
    v=$(pkg-config --modversion "$m" 2>/dev/null) && printf '  %-20s %s\n' "$m" "$v"
done
command -v Xwayland >/dev/null && echo "  Xwayland            $(Xwayland -version 2>&1 | head -1)"
ls /usr/lib/qt6/libexec/qtwaylandscanner /usr/lib/x86_64-linux-gnu/qt6/libexec/qtwaylandscanner 2>/dev/null | sed 's/^/  qtwaylandscanner    /'
echo "  wayland-scanner     $(wayland-scanner --version 2>&1)"
echo "  protocolos em       $(pkg-config --variable=pkgdatadir wayland-protocols 2>/dev/null)"
pd=$(pkg-config --variable=pkgdatadir wayland-protocols 2>/dev/null)
for x in staging/ext-session-lock staging/ext-idle-notify staging/ext-foreign-toplevel-list staging/ext-image-copy-capture staging/ext-workspace staging/xdg-activation staging/cursor-shape unstable/xdg-decoration stable/xdg-shell; do
    [ -d "$pd/$x" ] && echo "    tem: $x" || echo "    falta: $x"
done

# ---- 3. placa gráfica e sessão -----------------------------------------------------------------------
echo
echo "== Placa gráfica"
lspci -nnk 2>/dev/null | grep -A3 -E 'VGA|3D|Display' | grep -E 'VGA|3D|Display|Kernel driver' | sed 's/^/  /'
[ -r /sys/module/nvidia_drm/parameters/modeset ] && echo "  nvidia-drm modeset: $(cat /sys/module/nvidia_drm/parameters/modeset)"
[ -r /sys/module/nvidia_drm/parameters/fbdev ] && echo "  nvidia-drm fbdev:   $(cat /sys/module/nvidia_drm/parameters/fbdev)"
command -v nvidia-smi >/dev/null && echo "  driver NVIDIA: $(nvidia-smi --query-gpu=driver_version,name --format=csv,noheader 2>/dev/null)"
ls /dev/dri/ 2>/dev/null | tr '\n' ' ' | sed 's/^/  \/dev\/dri: /'; echo
echo "  sessão atual: ${XDG_SESSION_TYPE:-?}  ·  ecrãs:"
xrandr --listmonitors 2>/dev/null | sed 's/^/    /'
echo "  seatd/logind: $(systemctl is-active systemd-logind 2>/dev/null) · grupo video: $(id -nG | grep -qw video && echo sim || echo não)"
echo
echo "Feito. Mande ao Claude o ficheiro: $SAIDA"
