#!/bin/bash
# CarinaeOS Wayland — compilar e instalar SÓ as peças novas:
#   gravidade-wl (o gestor de janelas), aurora-wl (a Aurora para Wayland) e os lançadores de teste.
# NÃO toca no ambiente atual (X11): nomes, pastas e configurações próprios.
#   bash ~/carinaeos-correcoes/wayland/instalar.sh
set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
REG="$AQUI/compilar.log"
REG_AURORA="$AQUI/compilar-aurora.log"
REPO_SHELL="$HOME/Documentos/carinaeos-ambiente/shell"     # o código da Aurora de hoje (só é lido)
QML_HOJE=/usr/local/share/carinaeos/shell                   # o QML instalado da Aurora de hoje (só é lido)
CACHE="$HOME/.cache/carinaeos-wl"
echo "CarinaeOS Wayland — a compilar a Gravidade-wl e a Aurora-wl…"

# placas NVIDIA antigas: a janela de teste precisa do Xephyr (uma janela X à parte)
if grep -q '^nvidia ' /proc/modules 2>/dev/null && ! command -v Xephyr >/dev/null; then
    echo "  a instalar o Xephyr (janela de teste para a NVIDIA)…"
    sudo apt-get -o DPkg::Lock::Timeout=600 install -y xserver-xephyr >/dev/null && echo "  ok  Xephyr instalado"
fi
command -v Xephyr >/dev/null && echo "  ok  Xephyr disponível" || { grep -q '^nvidia ' /proc/modules && echo "  !! falta o Xephyr: sudo apt install xserver-xephyr"; }

scanner=$(pkg-config --variable=wayland_scanner wayland-scanner)

# --- 1) a Gravidade-wl -------------------------------------------------------------------------
compilar_gravidade() {
    cd "$AQUI/gravidade-wl" || return 1
    local wlr protos
    wlr=$(pkg-config --exists wlroots-0.19 && echo wlroots-0.19 || echo wlroots-0.18)
    protos=$(pkg-config --variable=pkgdatadir wayland-protocols)
    echo "+ $scanner server-header xdg-shell.xml xdg-decoration.xml carinae-shell-v1.xml"
    "$scanner" server-header "$protos/stable/xdg-shell/xdg-shell.xml" xdg-shell-protocol.h || return 1
    "$scanner" server-header "$protos/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml" xdg-decoration-unstable-v1-protocol.h || return 1
    "$scanner" server-header "$AQUI/protocolos/carinae-shell-v1.xml" carinae-shell-v1-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-shell-v1.xml" carinae-shell-v1-protocol.c || return 1
    "$scanner" server-header "$AQUI/protocolos/carinae-lock-v1.xml" carinae-lock-v1-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-lock-v1.xml" carinae-lock-v1-protocol.c || return 1
    "$scanner" server-header "$AQUI/protocolos/carinae-screenshot-v1.xml" carinae-screenshot-v1-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-screenshot-v1.xml" carinae-screenshot-v1-protocol.c || return 1
    "$scanner" server-header "$AQUI/protocolos/carinae-power-v1.xml" carinae-power-v1-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-power-v1.xml" carinae-power-v1-protocol.c || return 1
    "$scanner" server-header "$protos/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml" idle-inhibit-unstable-v1-protocol.h || return 1
    "$scanner" server-header "$AQUI/protocolos/carinae-output-v1.xml" carinae-output-v1-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-output-v1.xml" carinae-output-v1-protocol.c || return 1
    echo "+ cc gravidade-wl.c + protocolos ($wlr)"
    # shellcheck disable=SC2046
    cc -O2 -g -std=c11 -Wall -Wextra -Wno-unused-parameter -DWLR_USE_UNSTABLE -I. \
        $(pkg-config --cflags "$wlr" wayland-server xkbcommon cairo libdrm xcb libinput) \
        -o gravidade-wl gravidade-wl.c carinae-shell-v1-protocol.c carinae-lock-v1-protocol.c carinae-screenshot-v1-protocol.c carinae-power-v1-protocol.c carinae-output-v1-protocol.c \
        $(pkg-config --libs "$wlr" wayland-server xkbcommon cairo libdrm xcb libinput) -lm
}
if ! compilar_gravidade >"$REG" 2>&1; then
    echo "  !! a Gravidade-wl não compilou. As linhas do erro (mande ao Claude o ficheiro $REG):"
    grep -E "error|erro" "$REG" | head -20
    exit 1
fi
grep -c "warning" "$REG" | xargs -I{} echo "  ok  Gravidade-wl compilou ({} avisos)"

# --- 2) a Aurora-wl: uma CÓPIA do código da Aurora de hoje + as peças Wayland desta pasta -------
montar_aurora() {
    local fonte="$CACHE/aurora-fonte" cons="$CACHE/aurora-construcao"
    [ -f "$REPO_SHELL/src/main.cpp" ] || { echo "não encontrei o código da Aurora em $REPO_SHELL"; return 1; }
    echo "+ a juntar o código em $fonte"
    rm -rf "$fonte"
    mkdir -p "$fonte/protocolos"
    cp -a "$REPO_SHELL/src" "$REPO_SHELL/qml-modulos" "$fonte/" || return 1
    # o QML: o que está instalado hoje (é o mais recente); se não houver, o do repositório
    if [ -f "$QML_HOJE/shell/Main.qml" ]; then cp -a "$QML_HOJE" "$fonte/qml"; else cp -a "$REPO_SHELL/qml" "$fonte/qml"; fi
    find "$fonte" -name '*.antes-carinae*' -delete
    # o que é só do X11 sai; as peças Wayland entram no lugar delas
    rm -f "$fonte/src/x11.h" "$fonte/src/x11.cpp"
    rm -rf "$fonte/src/energia" "$fonte/src/vigia"
    cp -a "$AQUI/aurora-wl/src/." "$fonte/src/" || return 1
    cp "$AQUI/aurora-wl/CMakeLists-wl.txt" "$fonte/CMakeLists.txt" || return 1
    cp "$AQUI/protocolos/carinae-shell-v1.xml" "$fonte/protocolos/" || return 1
    # a Dock desta sessão guarda a configuração à parte (dock-wl.json), para não mexer na de hoje
    if ! grep -q '/.config/carinaeos/dock.json' "$fonte/src/base/plasmoid.cpp"; then
        echo "o plasmoid.cpp já não tem o caminho da configuração da Dock: avise o Claude"; return 1
    fi
    sed -i 's#/.config/carinaeos/dock.json#/.config/carinaeos/dock-wl.json#' "$fonte/src/base/plasmoid.cpp"
    # o QML (a cópia) adaptado ao Wayland: miniaturas na prévia da Dock, luz noturna sem xrandr
    python3 "$AQUI/aurora-wl/adaptar-qml.py" "$fonte/qml" || return 1
    if grep -rqE '#include "(\.\./)*x11\.h"|xcb_' "$fonte/src"; then
        echo "ainda há código X11 na cópia:"; grep -rnE '#include "(\.\./)*x11\.h"|xcb_' "$fonte/src"; return 1
    fi
    echo "+ cmake"
    cmake -S "$fonte" -B "$cons" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=/usr/local || return 1
    echo "+ compilar"
    cmake --build "$cons" -j"$(nproc)" || return 1
}
if ! montar_aurora >"$REG_AURORA" 2>&1; then
    echo "  !! a Aurora-wl não compilou. As linhas do erro (mande ao Claude o ficheiro $REG_AURORA):"
    grep -E "error|erro|Error|não " "$REG_AURORA" | head -25
    exit 1
fi
echo "  ok  Aurora-wl compilou"

# --- 1b) a captura do ecrã para a sessão Wayland (carinae-captura-wl; a Captura em si é a mesma do X11) ---
compilar_captura() {
    cd "$AQUI/captura-wl" || return 1
    "$scanner" client-header "$AQUI/protocolos/carinae-screenshot-v1.xml" carinae-screenshot-v1-client-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-screenshot-v1.xml" carinae-screenshot-v1-protocol.c || return 1
    echo "+ cc carinae-captura-wl.c"
    # shellcheck disable=SC2046
    cc -O2 -g -std=c11 -Wall -Wextra -I. $(pkg-config --cflags wayland-client cairo) \
        -o carinae-captura-wl carinae-captura-wl.c carinae-screenshot-v1-protocol.c \
        $(pkg-config --libs wayland-client cairo)
}
if ! compilar_captura >>"$REG" 2>&1; then
    echo "  !! o carinae-captura-wl não compilou. As linhas do erro (mande ao Claude o ficheiro $REG):"
    grep -E "error|erro" "$REG" | head -20
    exit 1
fi
echo "  ok  carinae-captura-wl compilou"

# --- 1c) os monitores da sessão Wayland (carinae-monitores-wl + a Telas adaptada) ------------
compilar_monitores() {
    cd "$AQUI/monitores-wl" || return 1
    "$scanner" client-header "$AQUI/protocolos/carinae-output-v1.xml" carinae-output-v1-client-protocol.h || return 1
    "$scanner" private-code "$AQUI/protocolos/carinae-output-v1.xml" carinae-output-v1-protocol.c || return 1
    echo "+ cc carinae-monitores-wl.c"
    # shellcheck disable=SC2046
    cc -O2 -g -std=c11 -Wall -Wextra -I. $(pkg-config --cflags wayland-client) \
        -o carinae-monitores-wl carinae-monitores-wl.c carinae-output-v1-protocol.c $(pkg-config --libs wayland-client)
}
if ! compilar_monitores >>"$REG" 2>&1; then
    echo "  !! o carinae-monitores-wl não compilou. As linhas do erro (mande ao Claude o ficheiro $REG):"
    grep -E "error|erro" "$REG" | head -20
    exit 1
fi
# a Telas: uma CÓPIA da instalada hoje, adaptada (a de hoje não muda)
TELAS_HOJE=/usr/local/share/carinaeos/telas
[ -f "$TELAS_HOJE/telas.py" ] || TELAS_HOJE="$HOME/Documentos/carinaeos-ambiente/apps/telas"
rm -rf "$CACHE/telas-fonte"; mkdir -p "$CACHE/telas-fonte"
cp "$TELAS_HOJE/telas.py" "$TELAS_HOJE/Main.qml" "$CACHE/telas-fonte/" 2>/dev/null \
    && python3 "$AQUI/telas-wl/adaptar-telas.py" "$CACHE/telas-fonte" \
    && python3 -m py_compile "$CACHE/telas-fonte/telas.py" \
    || { echo "  !! não consegui adaptar a Telas (veja as linhas acima)"; exit 1; }
echo "  ok  carinae-monitores-wl compilou e a Telas foi adaptada"

# --- 2b) o ecrã de bloqueio da sessão Wayland (carinae-bloqueio-wl) ----------------------------
REG_BLOQ="$AQUI/compilar-bloqueio.log"
montar_bloqueio() {
    local fonte="$CACHE/bloqueio-fonte" cons="$CACHE/bloqueio-construcao"
    rm -rf "$fonte"
    mkdir -p "$fonte"
    cp "$AQUI/bloqueio-wl/main.cpp" "$AQUI/bloqueio-wl/Ecra.qml" "$AQUI/protocolos/carinae-lock-v1.xml" "$fonte/" || return 1
    cp "$AQUI/bloqueio-wl/CMakeLists-wl.txt" "$fonte/CMakeLists.txt" || return 1
    cmake -S "$fonte" -B "$cons" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=/usr/local || return 1
    cmake --build "$cons" -j"$(nproc)" || return 1
}
if ! montar_bloqueio >"$REG_BLOQ" 2>&1; then
    echo "  !! o ecrã de bloqueio não compilou. As linhas do erro (mande ao Claude o ficheiro $REG_BLOQ):"
    grep -E "error|erro|Error" "$REG_BLOQ" | head -25
    exit 1
fi
echo "  ok  ecrã de bloqueio (carinae-bloqueio-wl) compilou"

# --- 2c) a energia da sessão Wayland (carinae-energia-wl) ---------------------------------------
REG_ENER="$AQUI/compilar-energia.log"
montar_energia() {
    local fonte="$CACHE/energia-fonte" cons="$CACHE/energia-construcao"
    rm -rf "$fonte"
    mkdir -p "$fonte"
    cp "$AQUI/energia-wl/main.cpp" "$AQUI/protocolos/carinae-power-v1.xml" "$fonte/" || return 1
    cp "$AQUI/energia-wl/CMakeLists-wl.txt" "$fonte/CMakeLists.txt" || return 1
    cmake -S "$fonte" -B "$cons" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=/usr/local || return 1
    cmake --build "$cons" -j"$(nproc)" || return 1
}
if ! montar_energia >"$REG_ENER" 2>&1; then
    echo "  !! a energia não compilou. As linhas do erro (mande ao Claude o ficheiro $REG_ENER):"
    grep -E "error|erro|Error" "$REG_ENER" | head -25
    exit 1
fi
echo "  ok  energia (carinae-energia-wl) compilou"

# --- 3) instalar (só ficheiros novos, com nomes novos) -----------------------------------------
sudo install -m 755 "$AQUI/gravidade-wl/gravidade-wl" /usr/local/bin/gravidade-wl
sudo cmake --install "$CACHE/aurora-construcao" >>"$REG_AURORA" 2>&1 || { echo "  !! a instalação da Aurora-wl falhou (veja $REG_AURORA)"; exit 1; }
sudo install -m 755 "$AQUI/carinaeos-wl-testar" /usr/local/bin/carinaeos-wl-testar
sudo install -m 755 "$AQUI/carinaeos-wl-abrir" /usr/local/bin/carinaeos-wl-abrir
sudo install -m 755 "$AQUI/carinaeos-wl-sessao" /usr/local/bin/carinaeos-wl-sessao
sudo install -m 755 "$AQUI/captura-wl/carinae-captura-wl" /usr/local/bin/carinae-captura-wl
sudo install -m 755 "$AQUI/monitores-wl/carinae-monitores-wl" /usr/local/bin/carinae-monitores-wl
sudo install -d /usr/local/share/carinaeos-wl/telas
sudo install -m 644 "$CACHE/telas-fonte/telas.py" "$CACHE/telas-fonte/Main.qml" /usr/local/share/carinaeos-wl/telas/
sudo install -m 755 "$AQUI/telas-wl/carinae-telas-wl" /usr/local/bin/carinae-telas-wl
# a sessão própria: "CarinaeOS Wayland (em teste)" no ecrã de entrada (a sessão X11 continua lá, igual)
sudo install -m 755 "$AQUI/startcarinae-wl" /usr/local/bin/startcarinae-wl
sudo install -d /usr/share/wayland-sessions
sudo install -m 644 "$AQUI/carinaeos-wayland.desktop" /usr/share/wayland-sessions/carinaeos-wayland.desktop
command -v carinae-captura >/dev/null && grep -q captura.py "$(command -v carinae-captura)" \
    || echo "  (a Captura nova instala-se com o instalar-tudo.sh; até lá Ctrl+Alt+P no teste não a encontra)"
sudo cmake --install "$CACHE/bloqueio-construcao" >>"$REG_BLOQ" 2>&1 || { echo "  !! a instalação do ecrã de bloqueio falhou (veja $REG_BLOQ)"; exit 1; }
sudo cmake --install "$CACHE/energia-construcao" >>"$REG_ENER" 2>&1 || { echo "  !! a instalação da energia falhou (veja $REG_ENER)"; exit 1; }
# o serviço PAM do ecrã de bloqueio é o mesmo do de hoje (carinae-bloqueio); se faltar, põe-se
if [ ! -f /etc/pam.d/carinae-bloqueio ]; then
    printf '%s\n' '# CarinaeOS — ecrã de bloqueio' '@include common-auth' '@include common-account' | sudo tee /etc/pam.d/carinae-bloqueio >/dev/null
fi
echo "  ok  instalado: gravidade-wl, aurora-wl (QML em /usr/local/share/carinaeos-wl), carinaeos-wl-testar,"
echo "      carinaeos-wl-abrir, carinaeos-wl-sessao, carinae-bloqueio-wl, carinae-captura-wl, carinae-energia-wl,"
echo "      carinae-monitores-wl, carinae-telas-wl e a sessão \"CarinaeOS Wayland (em teste)\" no ecrã de entrada"

# NVIDIA: a sessão própria precisa do "modeset" do nvidia-drm (a janela de teste não precisa)
kms_nvidia() {   # o /sys/module/nvidia_drm/parameters/modeset só o root o lê
    [ "$(sudo cat /sys/module/nvidia_drm/parameters/modeset 2>/dev/null)" = Y ] && { echo ligado; return; }
    grep -qsE '^[^#]*options +nvidia[-_]drm .*modeset=1' /etc/modprobe.d/*.conf && { echo "ligado-depois-de-reiniciar"; return; }
    echo desligado
}
KMS=$(grep -q '^nvidia ' /proc/modules 2>/dev/null && kms_nvidia)
if [ "$KMS" = "ligado-depois-de-reiniciar" ]; then
    echo "  !! o modeset da NVIDIA está configurado mas ainda não está ativo: reinicie o computador"
elif [ "$KMS" = desligado ]; then
    echo
    echo "  A placa NVIDIA está sem o \"modeset\" (nvidia-drm.modeset=1). Sem ele a sessão Wayland própria"
    echo "  não mostra imagem (a janela de teste funciona na mesma). Ligá-lo normalmente não muda nada na"
    echo "  sessão X11 de hoje; para desfazer: sudo rm /etc/modprobe.d/carinaeos-nvidia-kms.conf && sudo update-initramfs -u"
    read -r -p "  Ligar agora? (precisa de reiniciar o computador) [s/N] " resp
    if [ "$resp" = s ] || [ "$resp" = S ]; then
        echo "options nvidia-drm modeset=1" | sudo tee /etc/modprobe.d/carinaeos-nvidia-kms.conf >/dev/null
        sudo update-initramfs -u >/dev/null 2>&1 && echo "  ok  ligado: reinicie o computador e escolha \"CarinaeOS Wayland (em teste)\" no ecrã de entrada" \
            || echo "  !! o update-initramfs falhou (veja: sudo update-initramfs -u)"
    else
        echo "  (fica como está; a sessão própria só vai funcionar depois de o ligar)"
    fi
elif grep -q '^nvidia ' /proc/modules 2>/dev/null; then
    echo "  ok  NVIDIA com modeset ligado: pode entrar na sessão \"CarinaeOS Wayland (em teste)\" pelo ecrã de entrada"
fi
echo

# dentro da sessão Wayland própria: não se fecha nada (seria fechar esta sessão); a versão nova entra
# da próxima vez que se entrar nela
if [ "${XDG_SESSION_DESKTOP:-}" = carinaeos-wayland ]; then
    echo "Está dentro da sessão Wayland: a versão nova entra quando terminar a sessão (Windows+Esc) e entrar outra vez."
    exit 0
fi
# fecha um teste antigo que tenha ficado aberto e abre o novo
pkill -x gravidade-wl 2>/dev/null; pkill -x aurora-wl 2>/dev/null; pkill -x carinae-energia-wl 2>/dev/null; pkill -f "Xephyr .*CarinaeOS Wayland" 2>/dev/null; sleep 0.5
echo "A abrir a janela de teste \"CarinaeOS Wayland (teste)\"…"
setsid carinaeos-wl-testar >/dev/null 2>&1 < /dev/null &
sleep 4
if pgrep -x gravidade-wl >/dev/null; then
    echo "  ok  a janela de teste está aberta (pode estar atrás desta)."
    pgrep -x aurora-wl >/dev/null && echo "  ok  a Aurora-wl está a correr lá dentro" \
        || echo "  !! a Aurora-wl não ficou a correr: mande ao Claude o ficheiro ~/.cache/carinaeos/aurora-wl.log"
    echo "      Lá dentro, com o rato em cima: Ctrl+Alt+Enter terminal · Ctrl+Alt+Tab alternar · Ctrl+Alt+M maximizar"
    echo "      Ctrl+Alt+Q fechar · Ctrl+Alt+L bloquear · Ctrl+Alt+P captura · Ctrl+Alt+G gravar · Ctrl+Alt+Esc sair"
else
    echo "  !! a janela de teste não arrancou. Mande ao Claude o ficheiro ~/.cache/carinaeos/gravidade-wl.log"
fi
echo "Para a abrir outra vez mais tarde: carinaeos-wl-testar"
