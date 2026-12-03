#!/usr/bin/python3
"""CarinaeOS — Documentos, aspeto "carinae" (de teste). Faz, a partir do Finder.qml (que não muda):
  Painel.qml  — um Documentos inteiro (barra lateral, barra de cima, abas, caminho, vistas, menus, diálogos)
                que trabalha com o objeto "arq" que lhe derem. Tem TODAS as funções do Finder.qml.
  Carinae.qml — a janela: um painel, ou dois painéis iguais lado a lado (como dois Documentos abertos na
                mesma janela), com «Copiar →» / «← Copiar» ao meio. É o janela.qml desta pasta.
Por cima do Finder vêm: cores neutras (o violeta só no que está escolhido), barra lateral numa coluna (as
suas pastas, discos com o espaço, rede com ligada/desligada, etiquetas), o caminho em pílulas que se pode
escrever (um clique), abas como num navegador, «Mover para ›» e «Copiar para ›» no botão direito, e um
clique num ficheiro mostra-o na metade da direita (PDF, foto, vídeo, texto) com o Passaporte por baixo.
Uso: fazer-carinae.py Finder.qml <pasta-de-saída>"""
import os
import re
import sys

ORIGEM, SAIDA = sys.argv[1], sys.argv[2]
AQUI = os.path.dirname(os.path.abspath(__file__))
s = open(ORIGEM, encoding='utf-8').read()


def troca(a, b, n=1):
    global s
    c = s.count(a)
    if c != n:
        sys.exit('fazer-carinae: esperava %d de %r, há %d' % (n, a[:80], c))
    s = s.replace(a, b)


def entre(inicio, fim, novo):
    global s
    a = s.index(inicio)
    b = s.index(fim, a) + len(fim)
    s = s[:a] + novo + s[b:]


# ======================================================================================================
# A. o aspeto (ainda com "arquivos" e "janela" como no Finder)
# ======================================================================================================

# ---- cores: neutras; o violeta só no que está escolhido e no botão principal --------------------------
entre('    QtObject {\n        id: t\n', '        readonly property string letra: "Inter"\n    }', '''    QtObject {
        id: t
        readonly property bool e: arquivos.escuro
        readonly property color fundo: e ? Tema.c("#1e1e20") : Tema.c("#ffffff")
        readonly property color barra: e ? Tema.c("#262628") : Tema.c("#f7f7f8")
        readonly property color mica: barra
        readonly property color lateral: e ? Tema.c("#232325") : Tema.c("#f2f2f4")
        readonly property color linhaLateral: e ? Tema.c("#363639") : Tema.c("#e2e2e6")
        readonly property color painel: e ? Tema.c("#2b2b2e") : Tema.c("#e9e9ed")
        readonly property color linha: e ? Tema.c("#363639") : Tema.c("#e6e6e9")
        readonly property color moldura: e ? Tema.c("#48484c") : Tema.rgba(0, 0, 0, 0.16)
        readonly property color texto: e ? Tema.c("#f2f2f5") : Tema.c("#1d1d1f")
        readonly property color texto2: e ? Tema.c("#d1d1d6") : Tema.c("#3c3c43")
        readonly property color texto3: e ? Tema.c("#98989d") : Tema.c("#7c7c82")
        readonly property color hover: e ? Tema.rgba(1, 1, 1, 0.07) : Tema.rgba(0, 0, 0, 0.05)
        readonly property color carregado: e ? Tema.rgba(1, 1, 1, 0.12) : Tema.rgba(0, 0, 0, 0.09)
        readonly property color acento: e ? Tema.c("#9b7bff") : Tema.c("#6d4ae0")
        readonly property color acentoTexto: Tema.c("#ffffff")
        readonly property color acentoAnel: e ? Tema.rgba(0.61, 0.48, 1, 0.6) : Tema.rgba(0.43, 0.29, 0.88, 0.5)
        readonly property color selecao: e ? Tema.rgba(0.61, 0.48, 1, 0.24) : Tema.rgba(0.43, 0.29, 0.88, 0.12)
        readonly property color selecaoHover: e ? Tema.rgba(0.61, 0.48, 1, 0.32) : Tema.rgba(0.43, 0.29, 0.88, 0.18)
        readonly property color selInativa: e ? Tema.c("#3c3c40") : Tema.c("#dedee3")
        readonly property color selIcone: e ? Tema.rgba(1, 1, 1, 0.12) : Tema.rgba(0, 0, 0, 0.07)
        readonly property color navSel: e ? Tema.rgba(0.61, 0.48, 1, 0.18) : Tema.rgba(0.43, 0.29, 0.88, 0.10)
        readonly property color faixa: e ? Tema.rgba(1, 1, 1, 0.03) : Tema.c("#f7f7f8")
        readonly property color segFundo: e ? Tema.c("#333336") : Tema.c("#e8e8ec")
        readonly property color segAtivo: e ? Tema.c("#4a4a4e") : Tema.c("#ffffff")
        readonly property color abas: e ? Tema.c("#1b1b1d") : Tema.c("#ececef")
        readonly property color abaAtiva: e ? Tema.c("#2c2c2f") : Tema.c("#ffffff")
        readonly property color campo: e ? Tema.c("#333336") : Tema.c("#ebebef")
        readonly property color campoBorda: e ? Tema.rgba(1, 1, 1, 0.08) : Tema.rgba(0, 0, 0, 0.06)
        readonly property color menu: e ? Tema.c("#2a2a2d") : Tema.c("#ffffff")
        readonly property color menuBorda: e ? Tema.c("#45454a") : Tema.c("#d9d9de")
        readonly property color perigo: Tema.c("#e5484d")
        readonly property color verde: Tema.c("#1f9d55")
        readonly property string letra: "Inter"
    }''')

# ---- estado novo: ver o ficheiro ao lado ---------------------------------------------------------------
troca('''    property int larguraNav: 210
''', '''    property int larguraNav: 220
    // ---- aspeto Carinae: um clique num ficheiro mostra-o na metade da direita --------------------------
    property bool verAoClicar: true
    property bool verFechado: false            // fechado no ×: volta no próximo clique num ficheiro
    property var selVer: null
    Timer { id: relogioVer; interval: 420; onTriggered: janela.selVer = janela.selecionado }
    readonly property var itemVer: (!duplo && verAoClicar && !verFechado && emPasta && selVer && !selVer.pasta && modoEscolher === "") ? selVer : null
    function urlFicheiro(c) { return "file://" + c.split("/").map(encodeURIComponent).join("/") }
    function tipoVer(nome) {
        const n = (nome || "").toLowerCase();
        if (/\\.pdf$/.test(n)) return "pdf";
        if (/\\.(jpe?g|png|webp|gif|bmp|svg|avif|tiff?|ico)$/.test(n)) return "foto";
        if (/\\.(mp4|mkv|webm|mov|avi|m4v|ogv|mp3|ogg|oga|flac|wav|m4a|opus|aac)$/.test(n)) return "video";
        if (/\\.(txt|md|markdown|log|conf|cfg|ini|json|ya?ml|xml|csv|tsv|py|sh|bash|js|ts|qml|c|h|cpp|hpp|rs|go|java|html?|css|desktop|service|toml|gcode|srt)$/.test(n)) return "texto";
        return "";
    }
    // os sítios para «Mover para ›» e «Copiar para ›»: as suas pastas, as afixadas e os discos
    readonly property var destinos: {
        const r = [], nav = arquivos.navLeve;
        for (let i = 0; i < nav.length; i++) {
            const m = nav[i];
            if (!m.caminho || m.caminho.startsWith("carinae:") || m.etiqueta || m.cofre || m.icone === "win:lixeira") continue;
            if (m.caminho === arquivos.caminho) continue;
            r.push({ nome: m.nome, caminho: m.caminho });
        }
        return r;
    }
    readonly property bool emItens: arquivos.pagina === "" || arquivos.pagina === "galeria" || arquivos.pagina === "pesquisa"
''')
troca('''    property bool lateralVisivel: true
''', '''    property bool lateralVisivel: true
    onSelecionadoChanged: {
        verFechado = false;
        if (selecionado && !selecionado.pasta && !selVer) relogioVer.restart();
        else { relogioVer.stop(); selVer = selecionado; }
    }
    onItemVerChanged: if (itemVer && arquivos.selecao.length === 1) arquivos.detalhes(arquivos.selecao[0])
''')

# com dois painéis a barra lateral de cada um é mais estreita; num painel apertado esconde-se (o botão mostra-a)
troca('''            width: janela.lateralVisivel ? janela.larguraNav : 0''', '''            width: !janela.lateralVisivel || (janela.duplo && janela.width < 760 && !janela.lateralPedida) ? 0
                   : janela.duplo ? Math.min(janela.larguraNav, 190) : janela.larguraNav''')
troca('''                    BotaoIco { nomeIco: "lateral"; dica: "Mostrar/ocultar a barra lateral (Ctrl+Alt+S)"
                               onClicado: janela.lateralVisivel = !janela.lateralVisivel }''', '''                    BotaoIco { nomeIco: "lateral"; dica: "Mostrar/ocultar a barra lateral (Ctrl+Alt+S)"
                               onClicado: { if (nav.width === 0 && janela.lateralVisivel) janela.lateralPedida = true; else janela.lateralVisivel = !janela.lateralVisivel } }''')
troca('''    property bool lateralVisivel: true
''', '''    property bool lateralVisivel: true
    property bool lateralPedida: false         // num painel apertado a barra lateral só aparece se a pedirem
''')
# ---- barra lateral: As suas pastas | Discos | Rede | Etiquetas -------------------------------------------
troca('''            else if (m.grupo) loc.push(m);
            else fav.push(m);
        }
        if (lixo) loc.push(lixo);''', '''            else if (m.grupo === "rede") rede.push(m);
            else if (m.grupo) loc.push(m);
            else fav.push(m);
        }
        if (lixo) fav.push(lixo);''')
troca('''        const fav = [], loc = [], etq = [];''', '''        const fav = [], loc = [], etq = [], rede = [];''')
troca('''        secao("fav", "Favoritos", fav);
        secao("loc", "Locais", loc);
        secao("etq", "Etiquetas", etq);''', '''        secao("fav", "AS SUAS PASTAS", fav);
        secao("loc", "DISCOS", loc);
        secao("rede", "REDE", rede);
        secao("etq", "ETIQUETAS", etq);''')
troca('''        width: ListView.view.width
        height: titulo ? (index === 0 ? 26 : 34) : comBarra ? 38 : 28
''', '''        width: ListView.view.width
        height: titulo ? (index === 0 ? 28 : 38) : comBarra ? 42 : 32
''')
troca('''            Text {
                x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                text: ln.modelData.cabecalho || ""
                color: t.texto3; font.pixelSize: 11; font.weight: Font.DemiBold
            }''', '''            Text {
                x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 7
                text: ln.modelData.cabecalho || ""
                color: t.texto3; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.6
            }''')
troca('''            radius: 6
            color: ln.atual || largarNav.containsDrag ? t.navSel : rln.containsMouse ? t.hover : "transparent"''', '''            radius: 8
            color: ln.atual || largarNav.containsDrag ? t.navSel : rln.containsMouse ? t.hover : "transparent"''')
troca('''            text: ln.modelData.nome || ""
            color: ln.modelData.rede && !ln.modelData.ligado ? t.texto3 : t.texto
            font.pixelSize: 13
            elide: Text.ElideRight
        }''', '''            text: ln.modelData.nome || ""
            color: ln.modelData.rede && !ln.modelData.ligado ? t.texto3 : t.texto
            font.pixelSize: 13; font.weight: ln.atual ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        // as partilhas de rede: um ponto verde (ligada) ou cinzento (desligada)
        Rectangle {
            visible: !ln.titulo && !!ln.modelData.rede
            anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: ln.comBarra ? -6 : 0
            width: 7; height: 7; radius: 3.5
            color: ln.modelData.ligado ? t.verde : t.texto3
        }''')

# ---- o caminho em pílulas: um clique no caminho (ou na pílula da pasta atual) deixa escrever o endereço --
entre('''                    // o nome da pasta (duplo clique: ir para outra pasta)
                    Text {
                        id: tituloPasta''', '''                            onDoubleClicked: endereco.editar()
                        }
                    }''', '''                    // o caminho em pílulas: clicar numa pílula vai para lá; clicar na da pasta atual ou no espaço
                    // livre deixa escrever o endereço; largar ficheiros numa pílula manda-os para lá
                    Item {
                        id: tituloPasta
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        Layout.minimumWidth: 80
                        clip: true
                        readonly property var todas: arquivos.migalhas
                        // num caminho apertado ficam só as últimas pastas (a atual sempre)
                        readonly property int cabem: width < 240 ? 1 : width < 400 ? 2 : 4
                        readonly property var vistas: todas.length > cabem ? todas.slice(todas.length - cabem) : todas
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 32; radius: 9
                            color: t.campo
                            border.width: 0.5; border.color: t.campoBorda
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.IBeamCursor
                            property real px: 0
                            onPressed: (r) => { px = r.x; if (r.button === Qt.RightButton) menuCaminho.popup() }
                            onPositionChanged: (r) => { if (pressed && Math.abs(r.x - px) > 6) janela.startSystemMove() }
                            onClicked: (r) => { if (r.button === Qt.LeftButton) endereco.editar() }
                        }
                        Row {
                            id: linhaPilulas
                            x: 4; anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text { visible: tituloPasta.todas.length > tituloPasta.cabem; anchors.verticalCenter: parent.verticalCenter
                                   text: "…"; color: t.texto3; font.pixelSize: 13; leftPadding: 6; rightPadding: 4 }
                            Repeater {
                                model: tituloPasta.vistas
                                delegate: Row {
                                    id: pil
                                    required property var modelData
                                    required property int index
                                    readonly property bool ultima: index === tituloPasta.vistas.length - 1
                                    spacing: 2
                                    IcoF { visible: pil.index > 0; anchors.verticalCenter: parent.verticalCenter; nome: "chevD"; lado: 10; cor: t.texto3; espessura: 2 }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(220, txtPil.implicitWidth + 20); height: 24; radius: 6
                                        color: (largarPil.containsDrag || rPil.containsMouse) ? t.hover : pil.ultima ? t.abaAtiva : "transparent"
                                        border.width: largarPil.containsDrag ? 2 : 0; border.color: t.acento
                                        Text { id: txtPil; anchors.centerIn: parent; width: Math.min(implicitWidth, 198)
                                               text: pil.modelData.nome; elide: Text.ElideMiddle
                                               color: pil.ultima ? t.texto : t.texto2; font.pixelSize: 13
                                               font.weight: pil.ultima ? Font.DemiBold : Font.Normal }
                                        MouseArea { id: rPil; anchors.fill: parent; hoverEnabled: true
                                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                    onClicked: (r) => {
                                                        if (r.button === Qt.RightButton) menuCaminho.popup();
                                                        else if (pil.ultima) endereco.editar();
                                                        else arquivos.entrar(pil.modelData.caminho);
                                                    } }
                                        DropArea {
                                            id: largarPil
                                            anchors.fill: parent
                                            enabled: !!pil.modelData.caminho && !pil.modelData.caminho.startsWith("carinae:")
                                            keys: ["text/uri-list"]
                                            onDropped: (d) => { arquivos.largarPara(pil.modelData.caminho, d.urls.map(u => u.toString()).join("\\n"), d.source !== null); d.acceptProposedAction() }
                                        }
                                    }
                                }
                            }
                        }
                    }''')
troca('''                    Item { Layout.fillWidth: true }

                    // as quatro vistas (Ícones, Lista, Colunas, Galeria)''', '''                    Item { width: 6 }

                    // as quatro vistas (Ícones, Lista, Colunas, Galeria)''')
# o campo do endereço fica por cima das pílulas (e não ao meio da barra)
troca('''                    visible: editando
                    anchors.centerIn: parent
                    width: Math.min(560, parent.width - 120); height: 34''', '''                    visible: editando
                    anchors.verticalCenter: parent.verticalCenter
                    x: tituloPasta.x + 10
                    width: Math.max(280, tituloPasta.width); height: 32''')
# a barra de cima mais leve: cortar/copiar/colar/nome/lixo/etiquetas estão no botão direito e nos atalhos
entre('''                    BotaoIco { nomeIco: "cortar"; dica: "Cortar (Ctrl+X)"''', '''                               onClicado: menuEtqBarra.popup(botaoEtq, 0, botaoEtq.height + 4) }''', '''                    Item { width: 2 }''')
troca('''                    BotaoIco { id: botaoPontos; nomeIco: "acoes"; seta: true; dica: "Ações"''', '''                    BotaoIco { nomeIco: "doisPaineis"; marcado: janela.duplo; dica: janela.duplo ? "Um só painel (F6)" : "Dois painéis lado a lado (F6)"
                               visible: janela.modoEscolher === ""; onClicado: janela.pedirDuplo() }
                    BotaoIco { nomeIco: "olho"; marcado: janela.verAoClicar
                               dica: janela.verAoClicar ? "Ver o ficheiro ao clicar: ligado" : "Ver o ficheiro ao clicar: desligado"
                               visible: janela.modoEscolher === "" && !janela.duplo
                               onClicado: { janela.verAoClicar = !janela.verAoClicar; janela.verFechado = false } }
                    BotaoIco { id: botaoPontos; nomeIco: "acoes"; seta: true; dica: "Ações"''')
troca('''            "renomear": "M4.5 19.5h4l10.3-10.3a2 2 0 0 0 0-2.8l-1.2-1.2a2 2 0 0 0-2.8 0L4.5 15.5zM13.5 6.5l4 4"
        })''', '''            "renomear": "M4.5 19.5h4l10.3-10.3a2 2 0 0 0 0-2.8l-1.2-1.2a2 2 0 0 0-2.8 0L4.5 15.5zM13.5 6.5l4 4",
            "doisPaineis": "M3.5 5h17v14h-17zM12 5v14",
            "olho": "M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5S2.5 12 2.5 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
            "setaDir": "M5 12h14M13 6l6 6-6 6",
            "setaEsq": "M19 12H5M11 6l-6 6 6 6",
            "menos": "M5 12h14"
        })''')

# com dois painéis cada barra de cima fica mais curta: as vistas, ordenar e novo estão no botão direito do fundo
troca('''                        id: segmentos
                        Layout.preferredWidth: 4 * 32 + 6; Layout.preferredHeight: 28''', '''                        id: segmentos
                        visible: !janela.duplo
                        Layout.preferredWidth: 4 * 32 + 6; Layout.preferredHeight: 28''')
troca('''                    BotaoIco { id: botaoOrdenar; nomeIco: "ordenar"; seta: true; dica: "Ordenar"; ativo: janela.emPasta''', '''                    BotaoIco { id: botaoOrdenar; visible: !janela.duplo; nomeIco: "ordenar"; seta: true; dica: "Ordenar"; ativo: janela.emPasta''')
troca('''                    BotaoIco { id: botaoNovo; nomeIco: "novaPasta"; seta: true; dica: "Novo"''', '''                    BotaoIco { id: botaoNovo; visible: !janela.duplo; nomeIco: "novaPasta"; seta: true; dica: "Novo"''')
troca('''                        Layout.preferredWidth: campoPesquisa.activeFocus || campoPesquisa.text ? Math.min(260, area.width * 0.26) : Math.min(180, area.width * 0.2)''', '''                        Layout.preferredWidth: campoPesquisa.activeFocus || campoPesquisa.text ? Math.min(260, area.width * 0.26) : janela.duplo ? 110 : Math.min(180, area.width * 0.2)''')

# ---- abas como num navegador: encostadas à esquerda, o nome da pasta e o × sempre à vista ----------------
troca('''                Layout.preferredHeight: separadores.count > 1 ? 30 : 0
                visible: separadores.count > 1''', '''                Layout.preferredHeight: 34
                visible: janela.modoEscolher === ""''')
troca('''                    anchors.left: parent.left; anchors.right: maisAba.left
                    height: parent.height''', '''                    anchors.left: parent.left; anchors.right: parent.right; anchors.rightMargin: 34
                    height: parent.height''')
troca('''                            width: linhaSeparadores.width / Math.max(1, separadores.count)''', '''                            width: Math.min(210, linhaSeparadores.width / Math.max(1, separadores.count))''')
troca('''                            Rectangle {   // o × aparece à esquerda debaixo do rato
                                x: 6; anchors.verticalCenter: parent.verticalCenter
                                width: 18; height: 18; radius: 4
                                visible: ratoSep.containsMouse || ratoX.containsMouse''', '''                            Rectangle {   // o × à direita, sempre à vista
                                x: parent.width - 24; anchors.verticalCenter: parent.verticalCenter
                                width: 18; height: 18; radius: 4
                                visible: separadores.count > 1''')
troca('''                            Row {
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 56)''', '''                            Rectangle { visible: sep.atual; anchors.top: parent.top; width: parent.width; height: 2; color: t.acento }
                            Row {
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, parent.width - 42)''')
troca('''                                    width: Math.min(implicitWidth, linhaSeparadores.width / Math.max(1, separadores.count) - 76)''', '''                                    width: Math.min(implicitWidth, Math.min(210, linhaSeparadores.width / Math.max(1, separadores.count)) - 62)''')
troca('''                    id: maisAba
                    anchors.right: parent.right''', '''                    id: maisAba
                    x: Math.min(parent.width - 30, separadores.count * Math.min(210, linhaSeparadores.width / Math.max(1, separadores.count)))''')

# ---- ver o ficheiro na metade da direita -----------------------------------------------------------------
troca('''                    anchors.left: parent.left; anchors.right: painelDir.left
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    clip: true

                    // páginas especiais''', '''                    anchors.left: parent.left; anchors.right: janela.itemVer ? painelVer.left : painelDir.left
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    clip: true

                    // páginas especiais''')
troca('''                    width: janela.painelDetalhes ? 280 : 0
                    visible: width > 0''', '''                    width: janela.painelDetalhes && !janela.itemVer ? 280 : 0
                    visible: width > 0''')
troca('''                    PainelDetalhes { anchors.fill: parent; anchors.leftMargin: 1 }
                }
            }''', '''                    PainelDetalhes { anchors.fill: parent; anchors.leftMargin: 1 }
                }

                // ver o ficheiro: a metade da direita (um clique num ficheiro)
                PainelVer {
                    id: painelVer
                    anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
                    width: janela.itemVer ? Math.round(parent.width / 2) : 0
                    visible: !!janela.itemVer
                }
            }''')
troca('''            // ---- 4. barra de caminho -------------------------------------------------------------------
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 26''', '''            // ---- 4. barra de caminho (no aspeto Carinae o caminho está nas pílulas, em cima) -----------------
            Rectangle {
                Layout.fillWidth: true
                visible: false
                Layout.preferredHeight: 0''')

# ---- o menu de um ficheiro: Mover para ›, Copiar para ›, o outro painel; e mais opções na Galeria/pesquisa --
troca('''        ItemMenuW { text: "Mudar o nome"; atalho: "F2"; visible: arquivos.pagina === ""; onTriggered: janela.renomearIndice = menuItem.indice }''',
      '''        ItemMenuW { text: "Mudar o nome"; atalho: "F2"; visible: janela.emItens; onTriggered: janela.renomearIndice = menuItem.indice }''')
troca('''        ItemMenuW { text: "Abrir num novo separador"; ico: "mais"; visible: menuItem.pasta; onTriggered: janela.novoSeparador(menuItem.it.caminho) }''',
      '''        MenuW {
            title: "Mover para"
            enabled: janela.emItens
            ItemMenuW { text: "O outro painel"; visible: janela.duplo && !!janela.outro && janela.outro.pagina === ""
                        onTriggered: arquivos.enviarSelecaoPara(janela.outro.caminho, true) }
            Repeater {
                model: janela.destinos
                delegate: ItemMenuW { required property var modelData; text: modelData.nome
                                      onTriggered: arquivos.enviarSelecaoPara(modelData.caminho, true) }
            }
        }
        MenuW {
            title: "Copiar para"
            enabled: janela.emItens
            ItemMenuW { text: "O outro painel"; visible: janela.duplo && !!janela.outro && janela.outro.pagina === ""
                        onTriggered: arquivos.enviarSelecaoPara(janela.outro.caminho, false) }
            Repeater {
                model: janela.destinos
                delegate: ItemMenuW { required property var modelData; text: modelData.nome
                                      onTriggered: arquivos.enviarSelecaoPara(modelData.caminho, false) }
            }
        }
        ItemMenuW { text: "Abrir num novo separador"; ico: "mais"; visible: menuItem.pasta; onTriggered: janela.novoSeparador(menuItem.it.caminho) }
        ItemMenuW { text: "Abrir no outro painel"; visible: menuItem.pasta && janela.modoEscolher === ""; onTriggered: janela.abrirNoOutro(menuItem.it.caminho) }''')
troca('''            title: "Etiquetar"
            enabled: arquivos.pagina === ""''', '''            title: "Etiquetar"
            enabled: janela.emItens''')
troca('''ico: "cadeado"; visible: arquivos.pagina === ""
                    onTriggered: arquivos.bloquear(menuItem.indice''', '''ico: "cadeado"; visible: janela.emItens
                    onTriggered: arquivos.bloquear(menuItem.indice''')

# ---- os componentes novos (ver ao lado), antes dos menus ----------------------------------------------
troca('''    // ======================================================================================================
    // menus (ao estilo do Windows 11''', open(os.path.join(AQUI, 'componentes.qml'), encoding='utf-8').read() + '''
    // ======================================================================================================
    // menus (ao estilo do Windows 11''')

# ======================================================================================================
# B. de janela para painel: o mesmo Documentos, a trabalhar com o objeto "arq" que lhe derem
# ======================================================================================================
entre('''ApplicationWindow {
    id: janela''', '''    onActiveChanged: if (active) arquivos.verificarPasta()
''', '''Item {
    id: janela
    // ---- o painel: o "arq" (o motor, um objeto Arquivos) e a janela onde está --------------------------
    property var arq: null
    property var win: null
    property var outro: null                   // o motor do outro painel (com dois painéis)
    property bool duplo: false
    property bool ativo: true                  // o painel onde se clicou por último (os atalhos são dele)
    property bool mostrarBotoes: true          // os botões da janela (só no painel da direita)
    property int semBorda: 0                   // a borda que não redimensiona a janela (a do meio)
    signal pedirDuplo()
    signal abrirNoOutro(string caminho)
    signal ativado()
    readonly property string modoEscolher: arquivos.escolher.modo || ""
    readonly property bool maximizada: !!win && win.maximizada
    readonly property bool active: !!win && win.active
    function startSystemMove() { win.startSystemMove() }
    function startSystemResize(b) { win.startSystemResize(b) }
    function showNormal() { win.showNormal() }
    function showMaximized() { win.showMaximized() }
    function showMinimized() { win.showMinimized() }
    function close() { win.close() }
    // clicar em qualquer sítio deste painel faz dele o painel ativo
    PointHandler { acceptedButtons: Qt.AllButtons; onActiveChanged: if (active) janela.ativado() }
''')
troca('''    font.family: t.letra
    font.pixelSize: 13
''', '')
# o motor: "arquivos" passa a ser o "arq" deste painel
s = re.sub(r'\barquivos\.', 'janela.arq.', s)
s = s.replace('target: arquivos\n', 'target: janela.arq\n')
for linha in s.split('\n'):
    if re.search(r'\barquivos\b', linha) and not linha.lstrip().startswith('//') \
            and 'arquivos-estilo' not in linha and 'Carinae Arquivos' not in linha and '"[documentos]' not in linha:
        sys.exit('fazer-carinae: ainda há "arquivos": %r' % linha.strip())


# os atalhos só no painel ativo
def atalho(m):
    bloco = m.group(0)
    if re.search(r'\benabled:', bloco):
        return re.sub(r'\benabled:\s*', 'enabled: janela.ativo && ', bloco, count=1)
    return bloco.replace('Shortcut {', 'Shortcut { enabled: janela.ativo;', 1)


s = re.sub(r'Shortcut \{[^{}]*\}', atalho, s)
s = '\n'.join(l.replace('Shortcut {', 'Shortcut { enabled: janela.ativo;', 1)
              if 'Shortcut {' in l and 'janela.ativo' not in l and 'enabled:' not in l else l for l in s.split('\n'))
if any('Shortcut {' in l and 'janela.ativo' not in l for l in s.split('\n')):
    sys.exit('fazer-carinae: um atalho ficou sem "janela.ativo"')
troca('''    Shortcut { enabled: janela.ativo; sequence: "Ctrl+T"; onActivated: janela.novoSeparador("") }''', '''    Shortcut { enabled: janela.ativo; sequence: "Ctrl+T"; onActivated: janela.novoSeparador("") }
    Shortcut { enabled: janela.ativo; sequence: "F6"; onActivated: janela.pedirDuplo() }''')
# a moldura: cada painel é um cartão; com dois painéis, o ativo tem a borda violeta
troca('''        radius: janela.maximizada ? 0 : 10
        color: t.fundo
        border.width: janela.maximizada ? 0 : 1
        border.color: t.moldura''', '''        radius: janela.maximizada && !janela.duplo ? 0 : 10
        color: t.fundo
        border.width: janela.duplo && janela.ativo ? 2 : janela.maximizada ? 0 : 1
        border.color: janela.duplo && janela.ativo ? t.acento : t.moldura''')
troca('''            model: janela.maximizada ? [] : [''', '''            model: janela.maximizada ? [] : ([''')
troca('''                { b: Qt.LeftEdge | Qt.BottomEdge, x: 0, y: -8, w: 8, h: 8, c: Qt.SizeBDiagCursor }
            ]''', '''                { b: Qt.LeftEdge | Qt.BottomEdge, x: 0, y: -8, w: 8, h: 8, c: Qt.SizeBDiagCursor }
            ]).filter(e => !(e.b & janela.semBorda))''')
troca('''                    anchors.leftMargin: 10; anchors.rightMargin: botoesJanela.width + 16''', '''                    anchors.leftMargin: 10; anchors.rightMargin: (botoesJanela.visible ? botoesJanela.width : 0) + 16''')
troca('''                Row {
                    id: botoesJanela
                    z: 20''', '''                Row {
                    id: botoesJanela
                    visible: janela.mostrarBotoes
                    z: 20''')

cab = ('// CarinaeOS — Documentos, aspeto Carinae: UM painel (um Documentos inteiro). Feito pelo\n'
       '// ferramentas/documentos-novo/fazer-carinae.py a partir do Finder.qml: não editar à mão.\n')
open(os.path.join(SAIDA, 'Painel.qml'), 'w', encoding='utf-8').write(cab + s)
open(os.path.join(SAIDA, 'Carinae.qml'), 'w', encoding='utf-8').write(open(os.path.join(AQUI, 'janela.qml'), encoding='utf-8').read())
print('Painel.qml (%d linhas) e Carinae.qml feitos' % s.count('\n'))
