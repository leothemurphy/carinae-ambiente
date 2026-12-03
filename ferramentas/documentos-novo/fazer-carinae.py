#!/usr/bin/python3
"""CarinaeOS — Documentos, aspeto "carinae" (de teste): faz o Carinae.qml a partir do Finder.qml.
O Finder.qml não muda: todas as funções dele (arrastar, menus, atalhos, etiquetas, cofre, rede…) ficam,
e por cima vêm:
  - cores do CarinaeOS (violeta), barra lateral numa coluna (as pastas, os discos com o espaço, a rede
    com ligada/desligada, as etiquetas);
  - o caminho em pílulas no cimo (largar ficheiros numa pílula manda-os para lá);
  - as abas sempre à vista;
  - um clique num ficheiro mostra-o na metade da direita: PDF para ler (VerPdf.qml), foto, vídeo a tocar
    (VerVideo.qml), texto; por baixo, o Passaporte (de onde veio, datas);
  - dois painéis lado a lado, como num programa de FTP (arrastar de um para o outro, Copiar →, Mover →).
Uso: fazer-carinae.py Finder.qml Carinae.qml"""
import sys

ORIGEM, DESTINO = sys.argv[1], sys.argv[2]
s = open(ORIGEM, encoding='utf-8').read()


def troca(a, b, n=1):
    global s
    c = s.count(a)
    if c != n:
        sys.exit('fazer-carinae: esperava %d de %r, há %d' % (n, a[:70], c))
    s = s.replace(a, b)


def entre(inicio, fim, novo):
    """Troca o bloco que começa em `inicio` e acaba em `fim` (inclusive)."""
    global s
    a = s.index(inicio)
    b = s.index(fim, a) + len(fim)
    s = s[:a] + novo + s[b:]


# ---- 1. cores do CarinaeOS --------------------------------------------------------------------------
entre('    QtObject {\n        id: t\n', '        readonly property string letra: "Inter"\n    }', '''    QtObject {
        id: t
        readonly property bool e: arquivos.escuro
        readonly property color fundo: e ? Tema.c("#17151f") : Tema.c("#fbfaff")
        readonly property color barra: e ? Tema.c("#1d1a28") : Tema.c("#ffffff")
        readonly property color mica: barra
        readonly property color lateral: e ? Tema.c("#1d1a28") : Tema.c("#ffffff")
        readonly property color linhaLateral: e ? Tema.c("#2e2940") : Tema.c("#eae5f4")
        readonly property color painel: e ? Tema.c("#221e30") : Tema.c("#f7f5fc")
        readonly property color linha: e ? Tema.c("#2e2940") : Tema.c("#ece8f5")
        readonly property color moldura: e ? Tema.c("#3a3350") : Tema.rgba(0.17, 0.1, 0.35, 0.22)
        readonly property color texto: e ? Tema.c("#ece8f7") : Tema.c("#1e1a2e")
        readonly property color texto2: e ? Tema.c("#c8c2dc") : Tema.c("#4a4460")
        readonly property color texto3: e ? Tema.c("#9a93b3") : Tema.c("#6b6582")
        readonly property color hover: e ? Tema.rgba(0.61, 0.48, 1, 0.10) : Tema.rgba(0.43, 0.29, 0.88, 0.07)
        readonly property color carregado: e ? Tema.rgba(0.61, 0.48, 1, 0.18) : Tema.rgba(0.43, 0.29, 0.88, 0.14)
        readonly property color acento: e ? Tema.c("#9b7bff") : Tema.c("#6d4ae0")
        readonly property color acentoTexto: Tema.c("#ffffff")
        readonly property color acentoAnel: e ? Tema.rgba(0.61, 0.48, 1, 0.6) : Tema.rgba(0.43, 0.29, 0.88, 0.5)
        readonly property color selecao: e ? Tema.rgba(0.61, 0.48, 1, 0.24) : Tema.rgba(0.43, 0.29, 0.88, 0.12)
        readonly property color selecaoHover: e ? Tema.rgba(0.61, 0.48, 1, 0.32) : Tema.rgba(0.43, 0.29, 0.88, 0.18)
        readonly property color selInativa: e ? Tema.c("#3a3350") : Tema.c("#e3ddf3")
        readonly property color selIcone: e ? Tema.rgba(0.61, 0.48, 1, 0.16) : Tema.rgba(0.43, 0.29, 0.88, 0.10)
        readonly property color navSel: e ? Tema.rgba(0.61, 0.48, 1, 0.20) : Tema.c("#eee8fd")
        readonly property color faixa: e ? Tema.rgba(1, 1, 1, 0.03) : Tema.c("#f8f6fd")
        readonly property color segFundo: e ? Tema.c("#2a2538") : Tema.c("#efebf8")
        readonly property color segAtivo: e ? Tema.c("#3a3350") : Tema.c("#ffffff")
        readonly property color abas: e ? Tema.c("#1a1724") : Tema.c("#f4f1fb")
        readonly property color abaAtiva: e ? Tema.c("#2a2538") : Tema.c("#ffffff")
        readonly property color campo: e ? Tema.c("#2a2538") : Tema.c("#f1edfb")
        readonly property color campoBorda: e ? Tema.rgba(1, 1, 1, 0.08) : Tema.rgba(0.43, 0.29, 0.88, 0.10)
        readonly property color menu: e ? Tema.c("#221e30") : Tema.c("#ffffff")
        readonly property color menuBorda: e ? Tema.c("#3a3350") : Tema.c("#e1dbf0")
        readonly property color perigo: Tema.c("#e5484d")
        readonly property color verde: Tema.c("#1f9d55")
        readonly property string letra: "Inter"
    }''')

# ---- 2. estado novo: dois painéis, ver ao lado ------------------------------------------------------
troca('''    property int larguraNav: 210
''', '''    property int larguraNav: 236
    // ---- aspeto Carinae: dois painéis (estilo FTP) e ver o ficheiro na metade da direita ----------------
    property bool duplo: false
    property var b: null                       // o segundo painel: outro "arquivos", criado ao ligar
    property string lado: "A"                  // o painel onde se clicou por último
    property bool verAoClicar: true            // um clique num ficheiro mostra-o à direita
    property bool verFechado: false            // fechado à mão: volta no próximo clique num ficheiro
    property int ancoraB: -1
    // o ficheiro que se vê à direita: aparece um pouco depois do clique (para o duplo clique não mudar de alvo)
    property var selVer: null
    Timer { id: relogioVer; interval: 420; onTriggered: janela.selVer = janela.selecionado }
    readonly property var itemVer: (!duplo && verAoClicar && !verFechado && emPasta && selVer && !selVer.pasta) ? selVer : null
    function ligarDuplo(on) {
        if (on && !b) b = paineis.criar(arquivos.pagina === "" ? arquivos.caminho : arquivos.casa);
        duplo = on;
        lado = "A";
    }
    // a barra lateral manda para o painel ativo
    function irPara(c) {
        if (duplo && lado === "B" && b && c && !c.startsWith("carinae:")) b.entrar(c);
        else arquivos.entrar(c);
    }
    function urlFicheiro(c) { return "file://" + c.split("/").map(encodeURIComponent).join("/") }
    function tipoVer(nome) {
        const n = (nome || "").toLowerCase();
        if (/\\.pdf$/.test(n)) return "pdf";
        if (/\\.(jpe?g|png|webp|gif|bmp|svg|avif|tiff?|ico)$/.test(n)) return "foto";
        if (/\\.(mp4|mkv|webm|mov|avi|m4v|ogv|mp3|ogg|oga|flac|wav|m4a|opus|aac)$/.test(n)) return "video";
        if (/\\.(txt|md|markdown|log|conf|cfg|ini|json|ya?ml|xml|csv|tsv|py|sh|bash|js|ts|qml|c|h|cpp|hpp|rs|go|java|html?|css|desktop|service|toml|gcode|srt)$/.test(n)) return "texto";
        return "";
    }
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

# a barra lateral: As suas pastas | Discos | Rede | Etiquetas (numa só coluna)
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

# ---- 3. a linha da barra lateral: escolhida a violeta cheio, discos em cartão, rede com sinal ----------
troca('''        width: ListView.view.width
        height: titulo ? (index === 0 ? 26 : 34) : comBarra ? 38 : 28
''', '''        width: ListView.view.width
        height: titulo ? (index === 0 ? 28 : 40) : comBarra ? 46 : 34
''')
troca('''            Text {
                x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                text: ln.modelData.cabecalho || ""
                color: t.texto3; font.pixelSize: 11; font.weight: Font.DemiBold
            }''', '''            Text {
                x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 7
                text: ln.modelData.cabecalho || ""
                color: t.texto3; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 0.8
            }''')
troca('''            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 1; anchors.bottomMargin: 1
            radius: 6
            color: ln.atual || largarNav.containsDrag ? t.navSel : rln.containsMouse ? t.hover : "transparent"
            border.width: largarNav.containsDrag ? 2 : 0; border.color: t.acento''', '''            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: ln.comBarra ? 3 : 1; anchors.bottomMargin: ln.comBarra ? 3 : 1
            radius: 10
            color: ln.atual ? t.acento : largarNav.containsDrag ? t.navSel : rln.containsMouse ? t.hover : ln.comBarra ? t.painel : "transparent"
            border.width: largarNav.containsDrag ? 2 : 0; border.color: t.acento''')
troca('''            nome: janela.glifo(ln.modelData); lado: 17
            cor: t.acento''', '''            nome: janela.glifo(ln.modelData); lado: 17
            cor: ln.atual ? t.acentoTexto : t.acento''')
troca('''            text: ln.modelData.nome || ""
            color: ln.modelData.rede && !ln.modelData.ligado ? t.texto3 : t.texto
            font.pixelSize: 13
            elide: Text.ElideRight
        }''', '''            text: ln.modelData.nome || ""
            color: ln.atual ? t.acentoTexto : ln.modelData.rede && !ln.modelData.ligado ? t.texto3 : t.texto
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
troca('''                else if (m.rede && !m.ligado) arquivos.ligarRede(m.redeIndice);
                else if (m.caminho) arquivos.entrar(m.caminho);''', '''                else if (m.rede && !m.ligado) arquivos.ligarRede(m.redeIndice);
                else if (m.caminho) janela.irPara(m.caminho);''')

# ---- 4. o caminho em pílulas no cimo (em vez do nome da pasta) --------------------------------------
entre('''                    // o nome da pasta (duplo clique: ir para outra pasta)
                    Text {
                        id: tituloPasta''', '''                            onDoubleClicked: endereco.editar()
                        }
                    }''', '''                    // o caminho em pílulas: clicar vai para lá, largar ficheiros numa pílula manda-os para lá
                    Item {
                        id: tituloPasta
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        Layout.minimumWidth: 80
                        clip: true
                        readonly property var todas: arquivos.migalhas
                        readonly property var vistas: todas.length > 4 ? todas.slice(todas.length - 4) : todas
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressed: (r) => { if (r.button === Qt.RightButton) menuCaminho.popup(); else janela.startSystemMove() }
                            onDoubleClicked: endereco.editar()
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(parent.width, linhaPilulas.implicitWidth + 8); height: 32; radius: 16
                            color: t.campo
                            Row {
                                id: linhaPilulas
                                x: 4; anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Text { visible: tituloPasta.todas.length > 4; anchors.verticalCenter: parent.verticalCenter
                                       text: "…"; color: t.texto3; font.pixelSize: 13; leftPadding: 6; rightPadding: 4 }
                                Repeater {
                                    model: tituloPasta.vistas
                                    delegate: Row {
                                        required property var modelData
                                        required property int index
                                        readonly property bool ultima: index === tituloPasta.vistas.length - 1
                                        spacing: 2
                                        IcoF { visible: index > 0; anchors.verticalCenter: parent.verticalCenter; nome: "chevD"; lado: 10; cor: t.texto3; espessura: 2 }
                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.min(220, txtPil.implicitWidth + 22); height: 24; radius: 12
                                            color: ultima ? t.acento : (largarPil.containsDrag || rPil.containsMouse) ? t.hover : "transparent"
                                            border.width: largarPil.containsDrag ? 2 : 0; border.color: t.acento
                                            Text { id: txtPil; anchors.centerIn: parent; width: Math.min(implicitWidth, 198)
                                                   text: modelData.nome; elide: Text.ElideMiddle
                                                   color: ultima ? t.acentoTexto : t.texto2; font.pixelSize: 13
                                                   font.weight: ultima ? Font.DemiBold : Font.Medium }
                                            MouseArea { id: rPil; anchors.fill: parent; hoverEnabled: true
                                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                        onClicked: (r) => { if (r.button === Qt.RightButton) menuCaminho.popup(); else arquivos.entrar(modelData.caminho) }
                                                        onDoubleClicked: endereco.editar() }
                                            DropArea {
                                                id: largarPil
                                                anchors.fill: parent
                                                enabled: !!modelData.caminho && !modelData.caminho.startsWith("carinae:")
                                                keys: ["text/uri-list"]
                                                onDropped: (d) => { arquivos.largarPara(modelData.caminho, d.urls.map(u => u.toString()).join("\\n"), d.source !== null); d.acceptProposedAction() }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }''')
troca('''                    Text {
                        id: tituloPasta''', '''                    Text {
                        id: tituloPastaAntigo''', 0)
troca('''                        Layout.maximumWidth: Math.max(60, area.width - 840)''', '''                        Layout.maximumWidth: Math.max(60, area.width - 840)''', 0)
# o espaço que sobrava a seguir ao nome: as pílulas já enchem a linha
troca('''                    Item { Layout.fillWidth: true }

                    // as quatro vistas (Ícones, Lista, Colunas, Galeria)''', '''                    Item { width: 6 }

                    // as quatro vistas (Ícones, Lista, Colunas, Galeria)''')
# a barra de cima fica mais leve (cortar, copiar, colar, mudar o nome, lixo e etiquetas estão no botão direito
# e nos atalhos): sobra espaço para as pílulas do caminho
entre('''                    BotaoIco { nomeIco: "cortar"; dica: "Cortar (Ctrl+X)"''', '''                               onClicado: menuEtqBarra.popup(botaoEtq, 0, botaoEtq.height + 4) }''', '''                    Item { width: 2 }''')
# os dois botões novos: dois painéis e ver ao lado
troca('''                    BotaoIco { id: botaoPontos; nomeIco: "acoes"; seta: true; dica: "Ações"''', '''                    BotaoIco { nomeIco: "doisPaineis"; marcado: janela.duplo; dica: "Dois painéis lado a lado (F6)"
                               onClicado: janela.ligarDuplo(!janela.duplo) }
                    BotaoIco { nomeIco: "olho"; marcado: janela.verAoClicar && !janela.duplo; ativo: !janela.duplo
                               dica: janela.verAoClicar ? "Ver o ficheiro ao clicar: ligado" : "Ver o ficheiro ao clicar: desligado"
                               onClicado: { janela.verAoClicar = !janela.verAoClicar; janela.verFechado = false } }
                    BotaoIco { id: botaoPontos; nomeIco: "acoes"; seta: true; dica: "Ações"''')
troca('''            "renomear": "M4.5 19.5h4l10.3-10.3a2 2 0 0 0 0-2.8l-1.2-1.2a2 2 0 0 0-2.8 0L4.5 15.5zM13.5 6.5l4 4"
        })''', '''            "renomear": "M4.5 19.5h4l10.3-10.3a2 2 0 0 0 0-2.8l-1.2-1.2a2 2 0 0 0-2.8 0L4.5 15.5zM13.5 6.5l4 4",
            "doisPaineis": "M3.5 5h17v14h-17zM12 5v14",
            "olho": "M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5S2.5 12 2.5 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
            "setaDir": "M5 12h14M13 6l6 6-6 6",
            "setaEsq": "M19 12H5M11 6l-6 6 6 6",
            "atualizar": "M19.5 12a7.5 7.5 0 1 1-2.2-5.3M19.5 4.5v4h-4",
            "abrirFora": "M14 4.5h5.5V10M19.5 4.5L11 13M18 14v4.5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 18.5v-11A1.5 1.5 0 0 1 5.5 6H10",
            "menos": "M5 12h14"
        })''')
troca('''    Shortcut { sequence: "Ctrl+T"; onActivated: janela.novoSeparador("") }''', '''    Shortcut { sequence: "Ctrl+T"; onActivated: janela.novoSeparador("") }
    Shortcut { sequence: "F6"; onActivated: janela.ligarDuplo(!janela.duplo) }''')

# ---- 5. abas sempre à vista ---------------------------------------------------------------------------
troca('''                Layout.preferredHeight: separadores.count > 1 ? 30 : 0
                visible: separadores.count > 1''', '''                Layout.preferredHeight: 34
                visible: janela.modoEscolher === ""''')

# ---- 6. o conteúdo: painel A | painel B (dois painéis) | ver o ficheiro (metade da direita) ------------
troca('''                    anchors.left: parent.left; anchors.right: painelDir.left
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    clip: true

                    // páginas especiais''', '''                    anchors.left: parent.left; anchors.right: janela.duplo ? painelB.left : janela.itemVer ? painelVer.left : painelDir.left
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    clip: true
                    // clicar aqui faz deste o painel ativo (a barra lateral manda para ele)
                    PointHandler { acceptedButtons: Qt.AllButtons; onActiveChanged: if (active) janela.lado = "A" }
                    Rectangle { z: 50; width: parent.width; height: 2; color: t.acento; visible: janela.duplo && janela.lado === "A" }

                    // páginas especiais''')
troca('''                    width: janela.painelDetalhes ? 280 : 0
                    visible: width > 0''', '''                    width: janela.painelDetalhes && !janela.itemVer && !janela.duplo ? 280 : 0
                    visible: width > 0''')
troca('''                    PainelDetalhes { anchors.fill: parent; anchors.leftMargin: 1 }
                }
            }''', '''                    PainelDetalhes { anchors.fill: parent; anchors.leftMargin: 1 }
                }

                // o segundo painel (dois painéis, como num programa de FTP)
                PainelExtra {
                    id: painelB
                    anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
                    width: janela.duplo ? Math.round(parent.width / 2) : 0
                    visible: janela.duplo
                }

                // ver o ficheiro: a metade da direita (um clique num ficheiro)
                PainelVer {
                    id: painelVer
                    anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
                    width: janela.itemVer ? Math.round(parent.width / 2) : 0
                    visible: !!janela.itemVer
                }
            }''')
# a barra de caminho de baixo deixa de ser precisa (o caminho está nas pílulas)
troca('''            // ---- 4. barra de caminho -------------------------------------------------------------------
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 26''', '''            // ---- 4. barra de caminho (no aspeto Carinae o caminho está nas pílulas, em cima) -----------------
            Rectangle {
                Layout.fillWidth: true
                visible: false
                Layout.preferredHeight: 0''')

# ---- 7. no menu de um ficheiro: mandar para o outro painel ------------------------------------------
troca('''        ItemMenuW { text: "Abrir num novo separador"; ico: "mais"; visible: menuItem.pasta; onTriggered: janela.novoSeparador(menuItem.it.caminho) }''',
      '''        ItemMenuW { text: "Abrir num novo separador"; ico: "mais"; visible: menuItem.pasta; onTriggered: janela.novoSeparador(menuItem.it.caminho) }
        ItemMenuW { text: "Abrir no outro painel"; visible: menuItem.pasta && arquivos.pagina === ""
                    onTriggered: { if (!janela.duplo) janela.ligarDuplo(true); janela.b.entrar(menuItem.it.caminho) } }
        ItemMenuW { text: "Copiar para o outro painel"; atalho: "→"; visible: janela.duplo && !!janela.b && arquivos.pagina === ""
                    onTriggered: arquivos.enviarSelecaoPara(janela.b.caminho, false) }
        ItemMenuW { text: "Mover para o outro painel"; visible: janela.duplo && !!janela.b && arquivos.pagina === ""
                    onTriggered: arquivos.enviarSelecaoPara(janela.b.caminho, true) }''')

# ---- 8. os componentes novos (antes dos menus) -------------------------------------------------------
NOVOS = open(__file__.replace('fazer-carinae.py', 'componentes.qml'), encoding='utf-8').read()
troca('''    // ======================================================================================================
    // menus (ao estilo do Windows 11''', NOVOS + '''
    // ======================================================================================================
    // menus (ao estilo do Windows 11''')

troca('// CarinaeOS', '// CarinaeOS — Documentos, aspeto Carinae (feito pelo fazer-carinae.py a partir do Finder.qml)\n// CarinaeOS', 1) if s.startswith('// CarinaeOS') else None
open(DESTINO, 'w', encoding='utf-8').write(s)
print('Carinae.qml feito (%d linhas)' % s.count('\n'))
