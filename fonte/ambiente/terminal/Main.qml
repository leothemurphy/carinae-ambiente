// CarinaeOS — Terminal Carinae: a janela (abas no topo, como o Terminal do Windows 11)
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import CarinaeOS.Terminal

ApplicationWindow {
    id: janela
    width: 960; height: 600
    minimumWidth: 420; minimumHeight: 240
    visible: true
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    title: abaAtual && abaAtual.tituloAba ? abaAtual.tituloAba + " — Carinae Terminal" : "Carinae Terminal"
    font.family: "Inter"; font.pixelSize: 13
    // o terminal é escuro: os menus (botão direito, "⋯") também, mesmo com o sistema no modo claro
    // (senão ficavam brancos com o texto claro por cima, e pareciam todos desativados)
    palette.window: "#1d1a29"
    palette.windowText: "#f2f0f6"
    palette.base: "#16131f"
    palette.text: "#f2f0f6"
    palette.button: "#2a2438"
    palette.buttonText: "#f2f0f6"
    palette.highlight: "#4a3d63"
    palette.highlightedText: "#ffffff"
    palette.toolTipBase: "#2a2438"
    palette.toolTipText: "#f2f0f6"
    palette.light: "#3a3350"
    palette.mid: "#26213a"
    palette.dark: "#100e18"

    // ---- aparência (de ~/.config/carinaeos/terminal.json) ------------------------------------------
    readonly property var cfg: configuracao.dados
    readonly property var paleta: cfg.paleta || ({})
    readonly property color corFundo: paleta.fundo || "#14111f"
    readonly property color corTexto: paleta.texto || "#e8e2f4"
    readonly property color corCursor: paleta.cursor || "#ffb46e"
    readonly property var cores16: (paleta.cores && paleta.fortes) ? paleta.cores.concat(paleta.fortes)
        : ["#2a2438", "#ff6f91", "#7ee0a6", "#ffb46e", "#7aa7ff", "#c792ea", "#5fd7d0", "#d8d0e8",
           "#5a5270", "#ff8fab", "#a3f0c2", "#ffd09e", "#a3c2ff", "#ddb3f5", "#8fe8e2", "#ffffff"]
    readonly property real opacidade: (cfg.opacidade !== undefined ? cfg.opacidade : 92) / 100
    readonly property string familia: cfg.fonte || "Monospace"
    property real zoom: 0
    readonly property real tamanho: (cfg.tamanho || 11) + zoom
    readonly property bool claro: (corFundo.r + corFundo.g + corFundo.b) / 3 > 0.6
    readonly property color corBarra: Qt.rgba(corFundo.r * 0.75, corFundo.g * 0.75, corFundo.b * 0.75 + 0.02, Math.min(1, opacidade + 0.04))
    readonly property color corAbaAtiva: Qt.rgba(corFundo.r, corFundo.g, corFundo.b, opacidade)
    readonly property bool maximizada: visibility === Window.Maximized || visibility === Window.FullScreen

    property var abaAtual: null
    property int contador: 0

    ListModel { id: abas }

    // uma aba nova sem comando mostra primeiro o ecrã de escolha («Este computador» ou um dispositivo SSH);
    // com comando (-e, administrador, chave…) abre logo
    function novaAba(comando, pasta, manter, titulo) {
        contador++;
        const semComando = !comando || comando.length === 0;
        abas.append({ ident: contador, comando: JSON.stringify(comando || []), pasta: pasta || (abaAtual ? abaAtual.pastaAtual : pastaInicial),
                      manter: !!manter, tituloFixo: titulo || "", escolher: semComando, pendente: "" });
        lista.currentIndex = abas.count - 1;
    }
    // o ecrã de escolha decidiu: arranca a aba (comando vazio = a shell deste computador)
    function arrancarAba(i, comando, titulo, texto) {
        if (i < 0 || i >= abas.count) return;
        abas.setProperty(i, "comando", JSON.stringify(comando || []));
        abas.setProperty(i, "tituloFixo", titulo || "");
        abas.setProperty(i, "pendente", texto || "");
        abas.setProperty(i, "escolher", false);
    }
    // os dispositivos SSH (lista em ~/.config/carinaeos/ssh-destinos.json)
    function novoId() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36); }
    function guardarDestino(d) {
        const l = (configuracao.destinos || []).slice();
        const i = l.findIndex(x => x.id === d.id);
        if (i >= 0) l[i] = d; else l.push(d);
        return configuracao.guardarDestinos(l);
    }
    function apagarDestino(id) {
        configuracao.guardarDestinos((configuracao.destinos || []).filter(x => x.id !== id));
    }
    // os Host do ~/.ssh/config que ainda não estão na lista
    function novosDoSshConfig() {
        const ja = (configuracao.destinos || []).map(x => x.alias || "");
        return configuracao.lerSshConfig().filter(h => ja.indexOf(h.alias) < 0);
    }
    function trazerSshConfig() {
        const l = (configuracao.destinos || []).slice();
        novosDoSshConfig().forEach(h => l.push({ id: novoId(), nome: h.alias, alias: h.alias, endereco: h.endereco,
                                                 porta: h.porta || 22, utilizador: h.utilizador || "", entrar: "perguntar" }));
        configuracao.guardarDestinos(l);
    }
    function fecharAba(i) {
        if (i < 0 || i >= abas.count) return;
        abas.remove(i);
        if (abas.count === 0) Qt.quit();
        else lista.currentIndex = Math.min(i, abas.count - 1);
    }
    Component.onCompleted: novaAba(comandoInicial, pastaInicial, manterInicial, tituloInicial)

    // ---- atalhos (os do Ctrl+Shift não chegam à shell, como nos outros terminais) -------------------
    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: janela.novaAba() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: configuracao.novaJanela(janela.abaAtual ? janela.abaAtual.pastaAtual : pastaInicial) }
    Shortcut { sequence: "Ctrl+Shift+W"; onActivated: janela.fecharAba(lista.currentIndex) }
    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: if (janela.abaAtual && janela.abaAtual.ecra) janela.abaAtual.ecra.copiar() }
    Shortcut { sequence: "Ctrl+Shift+V"; onActivated: if (janela.abaAtual && janela.abaAtual.ecra) janela.abaAtual.ecra.colar() }
    Shortcut { sequence: "Shift+Insert"; onActivated: if (janela.abaAtual && janela.abaAtual.ecra) janela.abaAtual.ecra.colar() }
    Shortcut { sequence: "Ctrl+Shift+A"; onActivated: if (janela.abaAtual && janela.abaAtual.ecra) janela.abaAtual.ecra.selecionarTudo() }
    Shortcut { sequence: "Ctrl+Shift+K"; onActivated: if (janela.abaAtual && janela.abaAtual.ecra) janela.abaAtual.ecra.limparHistorico() }
    Shortcut { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; onActivated: lista.currentIndex = (lista.currentIndex + 1) % abas.count }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]; onActivated: lista.currentIndex = (lista.currentIndex - 1 + abas.count) % abas.count }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++", "Ctrl+Shift+="]; onActivated: janela.zoom = Math.min(24, janela.zoom + 1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: janela.zoom = Math.max(-5, janela.zoom - 1) }
    Shortcut { sequence: "Ctrl+0"; onActivated: janela.zoom = 0 }
    Shortcut { sequence: "F11"; onActivated: janela.visibility = janela.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Repeater {
        model: 9
        Item { Shortcut { sequence: "Alt+" + (index + 1); onActivated: if (index < abas.count) lista.currentIndex = index } }
    }

    Rectangle {
        id: moldura
        anchors.fill: parent
        radius: janela.maximizada ? 0 : 10
        color: "transparent"
        clip: true
        border.width: janela.maximizada ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, janela.claro ? 0.25 : 0.09)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: moldura.border.width
            spacing: 0

            // ---- barra das abas (arrastar move a janela; duplo clique maximiza) -------------------------
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                color: janela.corBarra
                topLeftRadius: moldura.radius; topRightRadius: moldura.radius

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onPressed: (ev) => { if (ev.button === Qt.LeftButton) janela.startSystemMove(); }
                    onDoubleClicked: janela.visibility = janela.maximizada ? Window.Windowed : Window.Maximized
                    onClicked: (ev) => { if (ev.button === Qt.MiddleButton) janela.novaAba(); }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    spacing: 2
                    ListView {
                        id: lista
                        Layout.preferredWidth: Math.min(contentWidth, parent.width - 160)
                        Layout.fillHeight: true
                        Layout.topMargin: 6
                        orientation: ListView.Horizontal
                        interactive: false
                        spacing: 2
                        model: abas
                        currentIndex: 0
                        clip: true
                        delegate: Rectangle {
                            id: aba
                            required property int index
                            required property var model
                            readonly property bool atual: ListView.isCurrentItem
                            readonly property string texto: model.tituloFixo || (painel ? painel.tituloAba : "Terminal")
                            width: Math.max(110, Math.min(220, (janela.width - 200) / Math.max(1, abas.count)))
                            height: lista.height
                            topLeftRadius: 8; topRightRadius: 8
                            color: atual ? janela.corAbaAtiva : (ma.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                            // o painel de cada aba vive em "conteudo"; aqui só o apontador
                            property var painel: (conteudoRep.count, conteudoRep.itemAt(index))
                            Rectangle { visible: !aba.atual && aba.index < abas.count - 1 && !(lista.currentIndex === aba.index + 1)
                                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 16
                                        color: Qt.rgba(1, 1, 1, 0.12) }
                            Text {
                                id: simbolo
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                text: "❯"; color: aba.atual ? janela.corCursor : Qt.rgba(janela.corTexto.r, janela.corTexto.g, janela.corTexto.b, 0.6)
                                font.pixelSize: 12; font.bold: true
                            }
                            Text {
                                anchors.left: simbolo.right; anchors.leftMargin: 8
                                anchors.right: fechar.left; anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                text: aba.texto; elide: Text.ElideRight
                                color: Qt.rgba(janela.corTexto.r, janela.corTexto.g, janela.corTexto.b, aba.atual ? 1 : 0.65)
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: (ev) => { if (ev.button === Qt.MiddleButton) janela.fecharAba(aba.index); else lista.currentIndex = aba.index; }
                            }
                            Rectangle {
                                id: fechar
                                anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                                width: 22; height: 22; radius: 5
                                visible: aba.atual || ma.containsMouse || mf.containsMouse
                                color: mf.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                                Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: janela.corTexto }
                                MouseArea { id: mf; anchors.fill: parent; hoverEnabled: true; onClicked: janela.fecharAba(aba.index) }
                            }
                        }
                        onCurrentIndexChanged: Qt.callLater(janela.mudouAba)
                    }
                    BotaoBarra { texto: "+"; tamanhoLetra: 18; dica: "Nova aba (Ctrl+Shift+T)"; onClicado: janela.novaAba() }
                    BotaoBarra { texto: "⌄"; tamanhoLetra: 15; dica: "Mais"; onClicado: menuMais.popup() }
                    Item { Layout.fillWidth: true }
                    BotaoJanela { texto: "—"; onClicado: janela.showMinimized() }
                    BotaoJanela { texto: janela.maximizada ? "❐" : "☐"
                                  onClicado: janela.visibility = janela.maximizada ? Window.Windowed : Window.Maximized }
                    BotaoJanela { texto: "✕"; onClicado: janela.close() }
                    Item { Layout.preferredWidth: 4 }
                }
            }

            // ---- os terminais (um por aba; os escondidos continuam a correr) ------------------------------
            Item {
                id: conteudo
                Layout.fillWidth: true
                Layout.fillHeight: true
                Repeater {
                    id: conteudoRep
                    model: abas
                    delegate: Item {
                        id: painel
                        required property int index
                        required property var model
                        anchors.fill: parent
                        visible: index === lista.currentIndex
                        readonly property var ecra: carregador.item
                        readonly property string pastaAtual: (ecra && ecra.pasta) || model.pasta
                        readonly property string tituloAba: {
                            if (model.tituloFixo) return model.tituloFixo;      // o nome do dispositivo SSH, etc.
                            if (!ecra) return "Aba nova";
                            // o título que a shell pede ("leo@pc: ~/Documentos"); sem ele, o programa e a pasta
                            if (ecra.titulo) return ecra.titulo;
                            const p = (ecra.pasta || "").replace(/^\/home\/[^/]+/, "~");
                            return ecra.programa && ecra.programa !== "bash" && ecra.programa !== "zsh" && ecra.programa !== "fish"
                                ? ecra.programa : (p || "Terminal");
                        }
                        function focar() { if (ecra) ecra.focar(); else if (escolha.item) escolha.item.forceActiveFocus(); }
                        Loader {
                            id: escolha
                            anchors.fill: parent
                            active: painel.model.escolher
                            sourceComponent: EcraEscolha { aba: painel.index; ativo: painel.visible }
                        }
                        Loader {
                            id: carregador
                            anchors.fill: parent
                            active: !painel.model.escolher
                            onLoaded: {
                                if (painel.visible) item.focar();
                                if (painel.model.pendente) {        // o que se começou a escrever no ecrã de escolha
                                    const txt = painel.model.pendente;
                                    abas.setProperty(painel.index, "pendente", "");
                                    item.escrever(txt);         // já (as teclas seguintes vêm a seguir, pela ordem)
                                }
                            }
                            sourceComponent: Terminal {
                            id: ecra
                            anchors.fill: parent
                            comando: JSON.parse(painel.model.comando)
                            pastaInicial: painel.model.pasta
                            manter: painel.model.manter
                            familia: janela.familia
                            tamanho: janela.tamanho
                            cores: janela.cores16
                            fundo: janela.corFundo
                            texto: janela.corTexto
                            corCursor: janela.corCursor
                            formaCursor: janela.cfg.cursor || "barra"
                            opacidade: janela.opacidade
                            margem: janela.cfg.margem !== undefined ? janela.cfg.margem : 10
                            onTerminou: (codigo) => { if (!painel.model.manter) janela.fecharAba(painel.index); }
                            onMenuPedido: (x, y) => { menu.alvo = ecra; menu.popup(); }
                            onVisibleChanged: if (visible) focar()
                            }
                        }
                        // ao mudar o tamanho: "80×24" por um instante, como no Terminal do macOS
                        Rectangle {
                            id: tamanhoAviso
                            anchors.centerIn: parent
                            width: tt.implicitWidth + 24; height: 30; radius: 8
                            color: Qt.rgba(0, 0, 0, 0.6); opacity: 0
                            Text { id: tt; anchors.centerIn: parent; color: "white"; text: painel.ecra ? painel.ecra.colunas + " × " + painel.ecra.linhas : "" }
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Timer { id: esconderTam; interval: 700; onTriggered: tamanhoAviso.opacity = 0 }
                            Connections {
                                target: painel.ecra
                                function onTamanhoGrelhaMudou() { if (painel.visible && janela.active) { tamanhoAviso.opacity = 1; esconderTam.restart(); } }
                            }
                        }
                    }
                }
            }
        }

        // ---- redimensionar pelas bordas (a janela não tem moldura do gestor) ----------------------------
        Repeater {
            model: janela.maximizada ? [] : [
                { b: Qt.LeftEdge, x: 0, y: 8, w: 5, h: -16, c: Qt.SizeHorCursor },
                { b: Qt.RightEdge, x: -5, y: 8, w: 5, h: -16, c: Qt.SizeHorCursor },
                { b: Qt.TopEdge, x: 8, y: 0, w: -16, h: 4, c: Qt.SizeVerCursor },
                { b: Qt.BottomEdge, x: 8, y: -5, w: -16, h: 5, c: Qt.SizeVerCursor },
                { b: Qt.LeftEdge | Qt.TopEdge, x: 0, y: 0, w: 8, h: 8, c: Qt.SizeFDiagCursor },
                { b: Qt.RightEdge | Qt.BottomEdge, x: -8, y: -8, w: 8, h: 8, c: Qt.SizeFDiagCursor },
                { b: Qt.RightEdge | Qt.TopEdge, x: -8, y: 0, w: 8, h: 8, c: Qt.SizeBDiagCursor },
                { b: Qt.LeftEdge | Qt.BottomEdge, x: 0, y: -8, w: 8, h: 8, c: Qt.SizeBDiagCursor }
            ]
            delegate: MouseArea {
                required property var modelData
                x: modelData.x < 0 ? moldura.width + modelData.x : modelData.x
                y: modelData.y < 0 ? moldura.height + modelData.y : modelData.y
                width: modelData.w <= 0 ? moldura.width + modelData.w : modelData.w
                height: modelData.h <= 0 ? moldura.height + modelData.h : modelData.h
                cursorShape: modelData.c
                onPressed: janela.startSystemResize(modelData.b)
            }
        }
    }

    function mudouAba() {
        abaAtual = conteudoRep.itemAt(lista.currentIndex);
        if (abaAtual) abaAtual.focar();
    }
    onActiveChanged: if (active && abaAtual) abaAtual.focar()

    // ---- menus -------------------------------------------------------------------------------------
    Menu {
        id: menu
        property var alvo: null
        ItemMenu { text: "Copiar"; enabled: menu.alvo && menu.alvo.temSelecao; onTriggered: menu.alvo.copiar() }
        ItemMenu { text: "Colar"; onTriggered: menu.alvo.colar() }
        ItemMenu { text: "Selecionar tudo"; onTriggered: menu.alvo.selecionarTudo() }
        ItemMenu { text: "Limpar o histórico"; onTriggered: menu.alvo.limparHistorico() }
        MenuSeparator {}
        ItemMenu { text: "Nova aba"; onTriggered: janela.novaAba() }
        ItemMenu { text: "Abrir esta pasta nos Documentos"; onTriggered: configuracao.abrir("carinaeos-arquivos", [janela.abaAtual.pastaAtual]) }
        ItemMenu { text: "Ligar a um dispositivo SSH…"; onTriggered: janela.novaAba() }
        MenuSeparator {}
        ItemMenu { text: "Aparência do terminal…"; onTriggered: configuracao.abrir("carinae-terminal-aparencia", []) }
    }
    Menu {
        id: menuMais
        ItemMenu { text: "Nova aba"; atalho: "Ctrl+Shift+T"; onTriggered: janela.novaAba() }
        ItemMenu { text: "Nova janela"; atalho: "Ctrl+Shift+N"; onTriggered: configuracao.novaJanela(janela.abaAtual ? janela.abaAtual.pastaAtual : pastaInicial) }
        ItemMenu { text: "Nova aba como administrador"; onTriggered: janela.novaAba(["sudo", "-i"], "", false, "Administrador") }
        ItemMenu { text: "Trancar as senhas SSH"; onTriggered: configuracao.abrir("carinae-ssh", ["trancar"]) }
        MenuSeparator {}
        ItemMenu { text: "Aumentar a letra"; atalho: "Ctrl+="; onTriggered: janela.zoom = Math.min(24, janela.zoom + 1) }
        ItemMenu { text: "Diminuir a letra"; atalho: "Ctrl+−"; onTriggered: janela.zoom = Math.max(-5, janela.zoom - 1) }
        ItemMenu { text: "Ecrã inteiro"; atalho: "F11"; onTriggered: janela.visibility = janela.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
        MenuSeparator {}
        ItemMenu { text: "Aparência do terminal…"; onTriggered: configuracao.abrir("carinae-terminal-aparencia", []) }
    }

    // os botões da janela: caixinhas claras, iguais às da Gravidade em todas as janelas do CarinaeOS
    // (minimizar —, maximizar □, repor ⧉, fechar ×; o fechar fica vermelho debaixo do rato)
    component BotaoJanela: Item {
        id: bj
        property string texto: ""
        property string nomeIco: ""
        property bool perigo: false
        property bool fecho: false
        signal clicado()
        Layout.preferredWidth: 32; Layout.fillHeight: true
        readonly property string tipo: (perigo || fecho || texto === "✕" || nomeIco === "fechar") ? "fechar"
                                     : (texto === "—" || nomeIco === "minimizar") ? "min"
                                     : (texto === "❐" || nomeIco === "restaurar") ? "repor" : "max"
        readonly property bool vermelho: tipo === "fechar" && (mbj.containsMouse || mbj.pressed)
        readonly property color tinta: vermelho ? "#ffffff" : "#1a1a1f"
        Rectangle {
            anchors.centerIn: parent
            width: 28; height: 20; radius: 5
            opacity: bj.Window.active || mbj.containsMouse ? 1 : 0.62
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.35)
            gradient: Gradient {
                GradientStop { position: 0; color: bj.vermelho ? (mbj.pressed ? "#c73838" : "#ed5454")
                                                              : mbj.pressed ? "#cccccc" : mbj.containsMouse ? "#ffffff" : "#f7f7f7" }
                GradientStop { position: 1; color: bj.vermelho ? (mbj.pressed ? "#9e292e" : "#cc292e")
                                                              : mbj.pressed ? "#b3b3b3" : mbj.containsMouse ? "#e6e6e6" : "#d6d6d8" }
            }
            Rectangle { visible: bj.tipo === "min"; anchors.centerIn: parent; width: 10; height: 1.5; radius: 0.75; color: bj.tinta }
            Rectangle { visible: bj.tipo === "max"; anchors.centerIn: parent; width: 9; height: 9; color: "transparent"; border.width: 1.5; border.color: bj.tinta }
            Item {
                visible: bj.tipo === "repor"; anchors.centerIn: parent; width: 10; height: 10
                Rectangle { x: 2.5; y: 0; width: 7.5; height: 1.5; color: bj.tinta }
                Rectangle { x: 8.5; y: 0; width: 1.5; height: 7.5; color: bj.tinta }
                Rectangle { x: 0; y: 2.5; width: 7.5; height: 7.5; color: "transparent"; border.width: 1.5; border.color: bj.tinta }
            }
            Item {
                visible: bj.tipo === "fechar"; anchors.centerIn: parent; width: 12; height: 12
                Rectangle { anchors.centerIn: parent; width: 12; height: 1.6; radius: 0.8; rotation: 45; antialiasing: true; color: bj.tinta }
                Rectangle { anchors.centerIn: parent; width: 12; height: 1.6; radius: 0.8; rotation: -45; antialiasing: true; color: bj.tinta }
            }
        }
        MouseArea { id: mbj; anchors.fill: parent; hoverEnabled: true; onClicked: bj.clicado() }
    }

    component BotaoBarra: Rectangle {
        id: bb
        property string texto
        property string dica
        property int largura: 34
        property int tamanhoLetra: 13
        property bool perigo: false
        signal clicado()
        Layout.preferredWidth: largura
        Layout.fillHeight: largura > 40
        Layout.preferredHeight: largura > 40 ? -1 : 30
        Layout.alignment: Qt.AlignVCenter
        radius: largura > 40 ? 0 : 6
        color: mb.containsMouse ? (perigo ? "#c42b1c" : Qt.rgba(1, 1, 1, 0.1)) : "transparent"
        Text { anchors.centerIn: parent; text: bb.texto; color: mb.containsMouse && bb.perigo ? "white" : janela.corTexto; font.pixelSize: bb.tamanhoLetra }
        MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; onClicked: bb.clicado() }
        ToolTip.visible: mb.containsMouse && dica !== ""
        ToolTip.text: dica
        ToolTip.delay: 600
    }

    component ItemMenu: MenuItem {
        id: im
        property string atalho
        implicitHeight: 32
        contentItem: RowLayout {
            spacing: 24
            Text { text: im.text; color: im.enabled ? "#f2f0f6" : "#77737f"; Layout.fillWidth: true; leftPadding: im.checkable ? 22 : 4 }
            Text { text: im.atalho; color: "#a8a3b6"; font.pixelSize: 12; visible: im.atalho !== ""; rightPadding: 4 }
        }
    }

    // ---- o ecrã de escolha de cada aba nova (como o Termius): este computador ou um dispositivo SSH ---------
    // Enter (ou começar a escrever) abre este computador; setas escolhem; / procura; clique abre.
    component EcraEscolha: Rectangle {
        id: esc
        property int aba: -1
        property bool ativo: false
        color: Qt.rgba(janela.corFundo.r, janela.corFundo.g, janela.corFundo.b, janela.opacidade)
        focus: true
        onAtivoChanged: if (ativo) Qt.callLater(() => esc.forceActiveFocus())
        Component.onCompleted: if (ativo) Qt.callLater(() => esc.forceActiveFocus())

        readonly property color tinta: janela.corTexto
        readonly property color fraco: Qt.rgba(janela.corTexto.r, janela.corTexto.g, janela.corTexto.b, 0.6)
        readonly property color acento: janela.corCursor
        readonly property int largCartao: 262
        readonly property int colunas: Math.max(1, Math.floor((grade.width + 12) / (largCartao + 12)))
        property string filtro: ""
        property int sel: 0
        readonly property var itens: {
            const f = filtro.trim().toLowerCase();
            const l = [{ tipo: "local" }];
            (configuracao.destinos || []).forEach(d => {
                const txt = [d.nome, d.endereco, d.utilizador, d.alias].join(" ").toLowerCase();
                if (!f || txt.indexOf(f) >= 0) l.push({ tipo: "ssh", d: d });
            });
            if (!f) l.push({ tipo: "novo" });
            return l;
        }
        readonly property int novosConfig: { configuracao.destinos; return janela.novosDoSshConfig().length; }
        onItensChanged: sel = Math.min(sel, itens.length - 1)

        function alvoDe(d) {
            if (d.alias) return (d.utilizador ? d.utilizador + "@" : "") + (d.endereco || d.alias) + ((d.porta && d.porta !== 22) ? ":" + d.porta : "");
            return (d.utilizador ? d.utilizador + "@" : "") + d.endereco + ((d.porta && d.porta !== 22) ? ":" + d.porta : "");
        }
        function abrir(i) {
            const it = itens[i];
            if (!it) return;
            if (it.tipo === "local") janela.arrancarAba(aba, [], "");
            else if (it.tipo === "ssh") janela.arrancarAba(aba, ["carinae-ssh", "ligar", it.d.id], it.d.nome || it.d.endereco);
            else formulario.abrir(null);
        }
        function mover(dx, dy) {
            let n = sel + dx + dy * colunas;
            if (n < 0 || n >= itens.length) return;
            sel = n;
            const c = repetidor.itemAt(n);          // o escolhido fica à vista
            if (c && c.y < rolar.contentY) rolar.contentY = c.y;
            else if (c && c.y + c.height > rolar.contentY + rolar.height) rolar.contentY = c.y + c.height - rolar.height;
        }

        Keys.onPressed: (ev) => {
            if (formulario.visible || apagar.visible) return;
            const ctrl = ev.modifiers & Qt.ControlModifier;
            if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { abrir(sel); ev.accepted = true; }
            else if (ev.key === Qt.Key_Escape) { janela.arrancarAba(aba, [], ""); ev.accepted = true; }
            else if (ev.key === Qt.Key_Right) { mover(1, 0); ev.accepted = true; }
            else if (ev.key === Qt.Key_Left) { mover(-1, 0); ev.accepted = true; }
            else if (ev.key === Qt.Key_Down) { mover(0, 1); ev.accepted = true; }
            else if (ev.key === Qt.Key_Up) { mover(0, -1); ev.accepted = true; }
            else if ((ctrl && ev.key === Qt.Key_F) || (!ctrl && ev.text === "/")) { procura.forceActiveFocus(); ev.accepted = true; }
            else if (!ctrl && ev.text.length > 0 && ev.text.charCodeAt(0) >= 32) {
                // começou a escrever: é para este computador (o que escreveu vai para a shell)
                janela.arrancarAba(aba, [], "", ev.text); ev.accepted = true;
            }
        }

        MouseArea { anchors.fill: parent; onPressed: esc.forceActiveFocus() }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: Math.max(24, parent.height * 0.08)
            anchors.leftMargin: 32; anchors.rightMargin: 32; anchors.bottomMargin: 16
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                Layout.maximumWidth: 1000
                Layout.alignment: Qt.AlignHCenter
                spacing: 16
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    Text { text: "Onde abrir esta aba?"; color: esc.tinta; font.pixelSize: 22; font.weight: Font.DemiBold }
                    Text { text: "Enter ou começar a escrever: este computador  ·  setas para escolher  ·  / para procurar"
                           color: esc.fraco; font.pixelSize: 13 }
                }
                TextField {
                    id: procura
                    Layout.preferredWidth: 240
                    placeholderText: "Procurar dispositivo"
                    color: esc.tinta
                    placeholderTextColor: esc.fraco
                    leftPadding: 14
                    background: Rectangle { radius: 17; implicitHeight: 34; color: Qt.rgba(1, 1, 1, procura.activeFocus ? 0.10 : 0.06)
                                            border.color: procura.activeFocus ? esc.acento : Qt.rgba(1, 1, 1, 0.10) }
                    onTextChanged: { esc.filtro = text; esc.sel = text ? Math.min(1, esc.itens.length - 1) : 0; }
                    Keys.onReturnPressed: esc.abrir(esc.sel)
                    Keys.onEnterPressed: esc.abrir(esc.sel)
                    Keys.onEscapePressed: { text = ""; esc.forceActiveFocus(); }
                    Keys.onDownPressed: esc.forceActiveFocus()
                }
            }

            Flickable {
                id: rolar
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumWidth: 1000
                Layout.alignment: Qt.AlignHCenter
                contentHeight: grade.implicitHeight + 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Flow {
                    id: grade
                    width: rolar.width
                    spacing: 12
                    Repeater {
                        id: repetidor
                        model: esc.itens
                        delegate: Rectangle {
                            id: cartao
                            required property var modelData
                            required property int index
                            readonly property bool escolhido: esc.sel === index
                            readonly property bool eLocal: modelData.tipo === "local"
                            readonly property bool eNovo: modelData.tipo === "novo"
                            readonly property var d: modelData.d || ({})
                            width: esc.largCartao; height: 88; radius: 14
                            color: eNovo ? "transparent" : Qt.rgba(1, 1, 1, maCartao.containsMouse || escolhido ? 0.09 : 0.05)
                            border.width: escolhido ? 2 : 1
                            border.color: escolhido ? esc.acento : Qt.rgba(1, 1, 1, eNovo ? 0.22 : 0.09)
                            Rectangle {     // o ícone: a casa (este computador) ou o «❯_» (SSH)
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                width: 40; height: 40; radius: 10
                                visible: !cartao.eNovo
                                color: cartao.eLocal ? Qt.rgba(esc.acento.r, esc.acento.g, esc.acento.b, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                                Text { anchors.centerIn: parent; text: cartao.eLocal ? "⌂" : "❯_"
                                       color: cartao.eLocal ? esc.acento : esc.tinta; font.pixelSize: cartao.eLocal ? 20 : 14; font.bold: true }
                            }
                            Column {
                                visible: !cartao.eNovo
                                x: 66; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - (cartao.eLocal ? 12 : 40)
                                spacing: 3
                                Text { width: parent.width; elide: Text.ElideRight; color: esc.tinta; font.pixelSize: 15; font.weight: Font.DemiBold
                                       text: cartao.eLocal ? "Este computador" : (cartao.d.nome || cartao.d.endereco || "") }
                                Text { width: parent.width; elide: Text.ElideRight; color: esc.fraco; font.pixelSize: 12; font.family: janela.familia
                                       text: cartao.eLocal ? configuracao.esteComputador : (cartao.eNovo ? "" : esc.alvoDe(cartao.d)) }
                                Text { color: cartao.eLocal ? esc.acento : esc.fraco; font.pixelSize: 11
                                       text: cartao.eLocal ? "Enter"
                                             : ({ chave: "🔑 chave SSH", senha: "🔒 senha guardada", perguntar: "pede a senha" })[cartao.d.entrar || "senha"] || "" }
                            }
                            Text { visible: cartao.eNovo; anchors.centerIn: parent; text: "+  Dispositivo"; color: esc.fraco; font.pixelSize: 14 }
                            MouseArea {
                                id: maCartao
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: (ev) => {
                                    esc.sel = cartao.index;
                                    if (ev.button === Qt.RightButton && cartao.modelData.tipo === "ssh") { menuCartao.d = cartao.d; menuCartao.popup(); }
                                    else esc.abrir(cartao.index);
                                }
                            }
                            Rectangle {     // ⋯ (editar, chave, senha, apagar)
                                visible: cartao.modelData.tipo === "ssh" && (maCartao.containsMouse || maMais.containsMouse || cartao.escolhido)
                                anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
                                width: 28; height: 24; radius: 6
                                color: maMais.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                                Text { anchors.centerIn: parent; text: "⋯"; color: esc.tinta; font.pixelSize: 16 }
                                MouseArea { id: maMais; anchors.fill: parent; hoverEnabled: true
                                            onClicked: { menuCartao.d = cartao.d; menuCartao.popup(maMais, 0, maMais.height + 2); } }
                            }
                        }
                    }
                }
            }

            Text {
                visible: esc.novosConfig > 0 && !esc.filtro
                Layout.alignment: Qt.AlignHCenter
                text: "Há " + esc.novosConfig + (esc.novosConfig === 1 ? " dispositivo" : " dispositivos") + " no ~/.ssh/config que não estão aqui. <a href='#'>Trazer</a>"
                textFormat: Text.StyledText; linkColor: esc.acento; color: esc.fraco; font.pixelSize: 13
                onLinkActivated: janela.trazerSshConfig()
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
            }
        }

        Menu {
            id: menuCartao
            property var d: ({})
            ItemMenu { text: "Ligar"; onTriggered: janela.arrancarAba(esc.aba, ["carinae-ssh", "ligar", menuCartao.d.id], menuCartao.d.nome) }
            ItemMenu { text: "Editar…"; onTriggered: formulario.abrir(menuCartao.d) }
            ItemMenu { text: "Entrar sem senha (instalar a chave SSH)"; visible: menuCartao.d.entrar !== "chave"; height: visible ? implicitHeight : 0
                       onTriggered: janela.arrancarAba(esc.aba, ["carinae-ssh", "chave", menuCartao.d.id], "Chave → " + menuCartao.d.nome) }
            ItemMenu { text: "Mudar a senha guardada…"; visible: menuCartao.d.entrar === "senha"; height: visible ? implicitHeight : 0
                       onTriggered: janela.arrancarAba(esc.aba, ["carinae-ssh", "senha", menuCartao.d.id], "Senha de " + menuCartao.d.nome) }
            MenuSeparator {}
            ItemMenu { text: "Apagar…"; onTriggered: { apagar.d = menuCartao.d; apagar.visible = true; } }
        }

        // ---- confirmar apagar ----
        Rectangle {
            id: apagar
            property var d: ({})
            visible: false
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent }
            Rectangle {
                anchors.centerIn: parent
                width: 380; height: colApagar.implicitHeight + 40; radius: 14
                color: "#1d1a29"; border.color: Qt.rgba(1, 1, 1, 0.12)
                ColumnLayout {
                    id: colApagar
                    anchors.fill: parent; anchors.margins: 20; spacing: 14
                    Text { text: "Apagar «" + (apagar.d.nome || "") + "»?"; color: "#f2f0f6"; font.pixelSize: 16; font.weight: Font.DemiBold
                           Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: "Sai da lista. A senha guardada (se houver) também deixa de ser usada."; color: "#a8a3b6"
                           wrapMode: Text.Wrap; Layout.fillWidth: true }
                    RowLayout {
                        Layout.alignment: Qt.AlignRight; spacing: 8
                        BotaoTexto { texto: "Cancelar"; onClicado: { apagar.visible = false; esc.forceActiveFocus(); } }
                        BotaoTexto { texto: "Apagar"; destaque: true
                                     onClicado: { janela.apagarDestino(apagar.d.id); apagar.visible = false; esc.forceActiveFocus(); } }
                    }
                }
            }
        }

        // ---- novo dispositivo / editar ----
        Rectangle {
            id: formulario
            property var d: null
            property string entrar: "senha"
            visible: false
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            function abrir(d) {
                formulario.d = d;
                nome.text = d ? (d.nome || "") : "";
                endereco.text = d ? (d.alias || d.endereco || "") : "";
                porta.text = d ? String(d.porta || 22) : "22";
                utilizador.text = d ? (d.utilizador || "") : "";
                entrar = d ? (d.entrar || "senha") : "senha";
                erro.text = "";
                visible = true;
                (d ? nome : endereco).forceActiveFocus();
            }
            function fechar() { visible = false; esc.forceActiveFocus(); }
            function guardar(depois) {
                const e = endereco.text.trim();
                const p = parseInt(porta.text, 10);
                if (!e) { erro.text = "Escreve o endereço (IP ou nome)."; endereco.forceActiveFocus(); return; }
                if (!(p >= 1 && p <= 65535)) { erro.text = "A porta vai de 1 a 65535 (o SSH costuma ser a 22)."; porta.forceActiveFocus(); return; }
                const velho = formulario.d || {};
                const n = { id: velho.id || janela.novoId(), nome: nome.text.trim() || e, endereco: velho.alias ? (velho.endereco || e) : e,
                            porta: p, utilizador: utilizador.text.trim(), entrar: entrar };
                if (velho.alias && e === velho.alias) n.alias = velho.alias;
                if (velho.chave && entrar === "chave") n.chave = velho.chave;
                if (!janela.guardarDestino(n)) { erro.text = "Não consegui gravar a lista."; return; }
                visible = false;
                if (depois === "ligar") janela.arrancarAba(esc.aba, ["carinae-ssh", entrar === "chave" && velho.entrar !== "chave" ? "chave" : "ligar", n.id], n.nome);
                else esc.forceActiveFocus();
            }
            MouseArea { anchors.fill: parent }
            Keys.onEscapePressed: formulario.fechar()
            Rectangle {
                anchors.centerIn: parent
                width: Math.min(480, parent.width - 40); height: colForm.implicitHeight + 44; radius: 16
                color: "#1d1a29"; border.color: Qt.rgba(1, 1, 1, 0.12)
                ColumnLayout {
                    id: colForm
                    anchors.fill: parent; anchors.margins: 22; spacing: 10
                    Text { text: formulario.d ? "Editar dispositivo" : "Novo dispositivo"; color: "#f2f0f6"; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Campo { id: endereco; rotulo: "Endereço (IP ou nome)"; dica: "192.168.1.50"; KeyNavigation.tab: utilizador }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Campo { id: utilizador; rotulo: "Utilizador"; dica: "pi"; Layout.fillWidth: true; KeyNavigation.tab: porta }
                        Campo { id: porta; rotulo: "Porta"; dica: "22"; Layout.preferredWidth: 90; KeyNavigation.tab: nome
                                validator: IntValidator { bottom: 1; top: 65535 } }
                    }
                    Campo { id: nome; rotulo: "Nome (como aparece no cartão)"; dica: "Raspberry da sala" }
                    Text { text: "Entrar com"; color: "#a8a3b6"; font.pixelSize: 12; Layout.topMargin: 4 }
                    RowLayout {
                        spacing: 6
                        Repeater {
                            model: [["senha", "Senha guardada"], ["chave", "Chave SSH"], ["perguntar", "Perguntar sempre"]]
                            delegate: BotaoTexto {
                                required property var modelData
                                texto: modelData[1]
                                destaque: formulario.entrar === modelData[0]
                                onClicado: formulario.entrar = modelData[0]
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#a8a3b6"; font.pixelSize: 12
                        text: ({ senha: "A senha é pedida na primeira ligação e fica guardada cifrada (a senha mestra é pedida uma vez por sessão).",
                                 chave: "Na primeira ligação, o terminal põe a chave deste computador no dispositivo (pede a senha uma vez). Depois entra sem senha.",
                                 perguntar: "Não guarda nada: o dispositivo pede a senha em cada ligação." })[formulario.entrar]
                    }
                    Text { id: erro; visible: text !== ""; color: "#ff8f8f"; font.pixelSize: 13; Layout.fillWidth: true; wrapMode: Text.Wrap }
                    RowLayout {
                        Layout.alignment: Qt.AlignRight; Layout.topMargin: 6; spacing: 8
                        BotaoTexto { texto: "Cancelar"; onClicado: formulario.fechar() }
                        BotaoTexto { texto: "Guardar"; onClicado: formulario.guardar("") }
                        BotaoTexto { texto: "Guardar e ligar"; destaque: true; onClicado: formulario.guardar("ligar") }
                    }
                }
            }
        }
    }

    component Campo: ColumnLayout {
        id: cp
        property string rotulo
        property string dica
        property alias text: campo.text
        property alias validator: campo.validator
        Layout.fillWidth: true
        spacing: 4
        function forceActiveFocus() { campo.forceActiveFocus(); }
        Text { text: cp.rotulo; color: "#a8a3b6"; font.pixelSize: 12 }
        TextField {
            id: campo
            Layout.fillWidth: true
            placeholderText: cp.dica
            color: "#f2f0f6"; placeholderTextColor: "#6f6a7d"
            leftPadding: 12
            selectByMouse: true
            background: Rectangle { radius: 9; implicitHeight: 36; color: Qt.rgba(1, 1, 1, campo.activeFocus ? 0.10 : 0.06)
                                    border.color: campo.activeFocus ? janela.corCursor : Qt.rgba(1, 1, 1, 0.12) }
            Keys.onReturnPressed: formularioGuardar()
            Keys.onEnterPressed: formularioGuardar()
            function formularioGuardar() { let p = cp.parent; while (p && !p.guardar) p = p.parent; if (p) p.guardar("ligar"); }
        }
    }

    component BotaoTexto: Rectangle {
        id: bt
        property string texto
        property bool destaque: false
        signal clicado()
        implicitWidth: tbt.implicitWidth + 28; implicitHeight: 34; radius: 17
        color: destaque ? (mbt.containsMouse ? Qt.lighter(janela.corCursor, 1.1) : janela.corCursor)
                        : (mbt.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07))
        Text { id: tbt; anchors.centerIn: parent; text: bt.texto; color: bt.destaque ? "#1b1206" : "#f2f0f6"; font.weight: Font.DemiBold }
        MouseArea { id: mbt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bt.clicado() }
    }
}
