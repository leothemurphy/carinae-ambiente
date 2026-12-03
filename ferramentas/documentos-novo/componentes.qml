    // ======================================================================================================
    // aspeto Carinae: ver o ficheiro na metade da direita (um clique) e o segundo painel (estilo FTP)
    // ======================================================================================================
    component PainelVer: Rectangle {
        id: pv
        color: t.fundo
        readonly property var it: janela.itemVer
        readonly property string tipo: it ? janela.tipoVer(it.nome) : ""
        readonly property var d: (janela.detalhe && it && janela.detalhe.caminho === it.caminho) ? janela.detalhe : ({})
        property real zoom: 1
        property string textoVer: ""
        function anfitriao(u) { return (u || "").replace(/^[a-z]+:\/\//i, "").split("/")[0] }
        function ampliar(f) {
            if (tipo === "pdf" && carregador.item) carregador.item.ampliar(f);
            else zoom = Math.max(0.2, Math.min(8, zoom * f));
        }
        function lerTexto() {
            textoVer = "";
            if (tipo !== "texto" || !it) return;
            if (it.tamanhoNum > 1048576) { textoVer = "Este ficheiro é grande demais para ver aqui (" + it.tamanho + "). Use «Abrir»."; return; }
            const alvo = it.caminho;
            const x = new XMLHttpRequest();
            x.onreadystatechange = function() {
                if (x.readyState === XMLHttpRequest.DONE && pv.it && pv.it.caminho === alvo) pv.textoVer = x.responseText || "";
            };
            x.open("GET", janela.urlFicheiro(alvo));
            x.send();
        }
        onItChanged: { zoom = 1; lerTexto() }

        Rectangle { z: 5; width: 1; height: parent.height; color: t.linha }

        // cabeçalho: o ficheiro, o zoom, Abrir e fechar
        Rectangle {
            id: cabVer
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.leftMargin: 1
            height: 56
            color: t.barra
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.linha }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10
                spacing: 8
                Image {
                    Layout.preferredWidth: 30; Layout.preferredHeight: 30
                    sourceSize: Qt.size(60, 60)
                    source: pv.it ? "image://icones/" + pv.it.icone : ""
                }
                Column {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { width: parent.width; text: pv.it ? pv.it.nome : ""; color: t.texto; font.pixelSize: 14; font.weight: Font.Bold; elide: Text.ElideMiddle }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        color: t.texto3; font.pixelSize: 11.5
                        text: {
                            if (!pv.it) return "";
                            let partes = [];
                            if (pv.tipo === "pdf" && carregador.item && carregador.item.paginas > 0)
                                partes.push("Página " + carregador.item.pagina + " de " + carregador.item.paginas);
                            if (pv.it.tamanho) partes.push(pv.it.tamanho);
                            if (pv.d.origem) partes.push("veio de " + pv.anfitriao(pv.d.origem));
                            else partes.push(pv.it.data);
                            return partes.join("  ·  ");
                        }
                    }
                }
                BotaoIco { visible: pv.tipo === "pdf" || pv.tipo === "foto"; nomeIco: "menos"; dica: "Diminuir"; onClicado: pv.ampliar(1 / 1.25) }
                Text {
                    visible: pv.tipo === "pdf" || pv.tipo === "foto"
                    Layout.preferredWidth: 42; horizontalAlignment: Text.AlignHCenter
                    text: Math.round(100 * (pv.tipo === "pdf" && carregador.item ? carregador.item.escala : pv.zoom)) + "%"
                    color: t.texto2; font.pixelSize: 12
                }
                BotaoIco { visible: pv.tipo === "pdf" || pv.tipo === "foto"; nomeIco: "mais"; dica: "Aumentar"; onClicado: pv.ampliar(1.25) }
                Rectangle {
                    Layout.preferredWidth: txtAbrir.implicitWidth + 28; Layout.preferredHeight: 30
                    radius: 15
                    color: rAbrir.pressed ? Qt.darker(t.acento, 1.15) : t.acento
                    Text { id: txtAbrir; anchors.centerIn: parent; text: "Abrir"; color: t.acentoTexto; font.pixelSize: 12.5; font.weight: Font.DemiBold }
                    MouseArea { id: rAbrir; anchors.fill: parent; onClicked: if (arquivos.selecao.length === 1) janela.abrirItem(arquivos.selecao[0]) }
                }
                BotaoIco { nomeIco: "x"; dica: "Fechar a vista (volta no próximo clique)"; onClicado: janela.verFechado = true }
            }
        }

        // o ficheiro
        Item {
            id: corpoVer
            anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 1
            anchors.top: cabVer.bottom; anchors.bottom: passaporte.top
            clip: true

            // foto (a roda do rato com Ctrl aproxima)
            Rectangle { anchors.fill: parent; visible: pv.tipo === "foto"; color: t.e ? "#121018" : "#efecf6" }
            Flickable {
                id: flFoto
                anchors.fill: parent
                visible: pv.tipo === "foto"
                contentWidth: Math.max(width, foto.paintedWidth * pv.zoom)
                contentHeight: Math.max(height, foto.paintedHeight * pv.zoom)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Image {
                    id: foto
                    width: flFoto.width - 32; height: flFoto.height - 32
                    x: (flFoto.contentWidth - width) / 2; y: (flFoto.contentHeight - height) / 2
                    scale: pv.zoom
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    autoTransform: true
                    sourceSize: Qt.size(1600, 1600)
                    source: pv.tipo === "foto" && pv.it ? janela.urlFicheiro(pv.it.caminho) : ""
                }
                WheelHandler {
                    acceptedModifiers: Qt.ControlModifier
                    onWheel: (ev) => pv.ampliar(ev.angleDelta.y > 0 ? 1.15 : 1 / 1.15)
                }
            }

            // PDF (para ler) e vídeo (a tocar): cada um no seu ficheiro, para que falte um módulo não estrague a janela
            Loader {
                id: carregador
                anchors.fill: parent
                active: pv.tipo === "pdf" || pv.tipo === "video"
                source: pv.tipo === "pdf" ? "VerPdf.qml" : pv.tipo === "video" ? "VerVideo.qml" : ""
                onStatusChanged: if (status === Loader.Error) console.log("[documentos] ver ao lado: falta o módulo para", pv.tipo)
            }
            Binding { target: carregador.item; property: "ficheiro"; value: pv.it ? pv.it.caminho : ""; when: carregador.status === Loader.Ready }
            Binding { target: carregador.item; property: "escuro"; value: t.e; when: carregador.status === Loader.Ready }
            Column {
                anchors.centerIn: parent
                width: parent.width - 60
                spacing: 8
                visible: carregador.status === Loader.Error
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                       text: pv.tipo === "pdf" ? "Para ler PDF aqui falta um pacote" : "Para ver vídeos aqui falta um pacote"
                       color: t.texto; font.pixelSize: 15; font.weight: Font.DemiBold }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                       text: "sudo apt install " + (pv.tipo === "pdf" ? "qml6-module-qtquick-pdf" : "qml6-module-qtmultimedia")
                       color: t.texto3; font.pixelSize: 12; font.family: "monospace" }
            }

            // texto
            Flickable {
                id: flTexto
                anchors.fill: parent
                visible: pv.tipo === "texto"
                contentHeight: txtVer.paintedHeight + 32
                contentWidth: width
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: BarraRolar {}
                TextEdit {
                    id: txtVer
                    x: 18; y: 16; width: flTexto.width - 36
                    readOnly: true; selectByMouse: true
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    text: pv.textoVer
                    color: t.texto; selectionColor: t.acento; selectedTextColor: t.acentoTexto
                    font.family: "monospace"; font.pixelSize: 12.5
                }
            }

            // o resto: o ícone grande e o tipo
            Column {
                anchors.centerIn: parent
                spacing: 12
                visible: pv.tipo === ""
                Image { anchors.horizontalCenter: parent.horizontalCenter; width: 128; height: 128; sourceSize: Qt.size(256, 256)
                        source: pv.it ? "image://icones/" + pv.it.icone : "" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: pv.it ? pv.it.tipo : ""; color: t.texto2; font.pixelSize: 13 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Sem pré-visualização. Use «Abrir»."; color: t.texto3; font.pixelSize: 12 }
            }
        }

        // o Passaporte: de onde veio e as datas
        Rectangle {
            id: passaporte
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.leftMargin: 1
            height: 40
            color: t.barra
            Rectangle { width: parent.width; height: 1; color: t.linha }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: 14; width: parent.width - 28
                spacing: 12
                clip: true
                Text { text: "PASSAPORTE"; color: t.acento; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 0.8; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 100
                    elide: Text.ElideRight
                    color: t.texto2; font.pixelSize: 12
                    text: {
                        const p = [];
                        if (pv.d.origem) p.push("Descarregado de " + pv.anfitriao(pv.d.origemPagina || pv.d.origem));
                        if (pv.d.modificado) p.push("modificado " + pv.d.modificado);
                        if (pv.d.acedido) p.push("último uso " + pv.d.acedido);
                        if (pv.d.local) p.push(pv.d.local);
                        return p.length ? p.join("   ·   ") : (pv.it ? pv.it.data : "");
                    }
                }
            }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton
                        onClicked: if (arquivos.selecao.length === 1) propriedades.abrirPara(arquivos.selecao[0]) }
        }
    }

    // o segundo painel: uma lista simples de outra pasta, com arrastar de um lado para o outro
    component PainelExtra: Rectangle {
        id: pe
        color: t.fundo
        readonly property var bb: janela.b
        readonly property var itens: bb ? bb.lista : []
        readonly property var sel: bb ? bb.selecao : []
        function seta(i) { return sel.indexOf(i) !== -1 }
        Connections {
            target: pe.bb
            ignoreUnknownSignals: true
            function onAviso(texto) { aviso.mostrar(texto) }
        }
        PointHandler { acceptedButtons: Qt.AllButtons; onActiveChanged: if (active) janela.lado = "B" }
        Rectangle { z: 5; width: 1; height: parent.height; color: t.linha }
        Rectangle { z: 50; width: parent.width; height: 2; color: t.acento; visible: janela.lado === "B" }

        // cabeçalho: voltar, subir, o caminho em pílulas, copiar/mover para o outro lado, fechar
        Rectangle {
            id: cabB
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.leftMargin: 1
            height: 48
            color: t.barra
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.linha }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                spacing: 4
                BotaoIco { nomeIco: "chevE"; ativo: !!pe.bb && pe.bb.podeVoltar; dica: "Voltar"; onClicado: pe.bb.voltar() }
                BotaoIco { nomeIco: "chevCima"; dica: "Pasta de cima"; onClicado: pe.bb.subir() }
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 30
                    clip: true
                    readonly property var todas: pe.bb ? pe.bb.migalhas : []
                    readonly property var vistas: todas.length > 3 ? todas.slice(todas.length - 3) : todas
                    Row {
                        id: pilB
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater {
                            model: parent.parent.vistas
                            delegate: Row {
                                required property var modelData
                                required property int index
                                spacing: 2
                                IcoF { visible: index > 0; anchors.verticalCenter: parent.verticalCenter; nome: "chevD"; lado: 10; cor: t.texto3; espessura: 2 }
                                Rectangle {
                                    readonly property bool ultima: index === pilB.parent.vistas.length - 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(180, tB.implicitWidth + 20); height: 24; radius: 12
                                    color: ultima ? t.navSel : (lpB.containsDrag || rpB.containsMouse) ? t.hover : "transparent"
                                    border.width: lpB.containsDrag ? 2 : 0; border.color: t.acento
                                    Text { id: tB; anchors.centerIn: parent; width: Math.min(implicitWidth, 160); elide: Text.ElideMiddle
                                           text: modelData.nome; color: parent.ultima ? t.acento : t.texto2; font.pixelSize: 12
                                           font.weight: parent.ultima ? Font.DemiBold : Font.Medium }
                                    MouseArea { id: rpB; anchors.fill: parent; hoverEnabled: true; onClicked: pe.bb.entrar(modelData.caminho) }
                                    DropArea { id: lpB; anchors.fill: parent; keys: ["text/uri-list"]
                                               enabled: !!modelData.caminho && !modelData.caminho.startsWith("carinae:")
                                               onDropped: (d) => { pe.bb.largarPara(modelData.caminho, d.urls.map(u => u.toString()).join("\n"), d.source !== null && d.action === Qt.MoveAction); d.acceptProposedAction() } }
                                }
                            }
                        }
                    }
                }
                BotaoIco { nomeIco: "setaEsq"; ativo: pe.sel.length > 0 && arquivos.pagina === ""; dica: "Copiar o que está escolhido aqui para o painel da esquerda"
                           onClicado: pe.bb.enviarSelecaoPara(arquivos.caminho, false) }
                BotaoIco { nomeIco: "setaDir"; ativo: arquivos.selecao.length > 0 && arquivos.pagina === ""; dica: "Copiar o que está escolhido à esquerda para aqui"
                           onClicado: arquivos.enviarSelecaoPara(pe.bb.caminho, false) }
                BotaoIco { nomeIco: "x"; dica: "Fechar o segundo painel (F6)"; onClicado: janela.ligarDuplo(false) }
            }
        }

        // a lista
        ListView {
            id: listaB
            anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 1
            anchors.top: cabB.bottom; anchors.bottom: rodapeB.top
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: pe.itens
            ScrollBar.vertical: BarraRolar {}
            focus: janela.lado === "B"
            Keys.onPressed: (ev) => {
                if (!pe.bb) return;
                const n = pe.itens.length, atual = pe.sel.length ? pe.sel[pe.sel.length - 1] : -1;
                let novo = -1;
                if (ev.key === Qt.Key_Down) novo = Math.min(n - 1, atual + 1);
                else if (ev.key === Qt.Key_Up) novo = Math.max(0, atual - 1);
                else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { if (atual >= 0) pe.bb.abrir(atual); ev.accepted = true; return; }
                else if (ev.key === Qt.Key_Backspace) { pe.bb.subir(); ev.accepted = true; return; }
                else if (ev.key === Qt.Key_Delete) { pe.bb.apagarSelecao(!!(ev.modifiers & Qt.ShiftModifier)); ev.accepted = true; return; }
                else if (ev.key === Qt.Key_F2) { if (atual >= 0) renomearB.abrirPara(atual); ev.accepted = true; return; }
                else if (ev.matches(StandardKey.Copy)) { pe.bb.copiarSelecao(false); ev.accepted = true; return; }
                else if (ev.matches(StandardKey.Cut)) { pe.bb.copiarSelecao(true); ev.accepted = true; return; }
                else if (ev.matches(StandardKey.Paste)) { pe.bb.colar(); ev.accepted = true; return; }
                else if (ev.matches(StandardKey.SelectAll)) { pe.bb.selecionarTudo(); ev.accepted = true; return; }
                if (novo >= 0) { pe.bb.selecionar(novo, false); janela.ancoraB = novo; listaB.positionViewAtIndex(novo, ListView.Contain); ev.accepted = true; }
            }
            delegate: Rectangle {
                id: lb
                required property var modelData
                required property int index
                readonly property bool marcado: pe.seta(index)
                width: listaB.width; height: 32
                color: marcado ? (janela.lado === "B" ? t.acento : t.selInativa) : (lbDrop.containsDrag || rlb.containsMouse) ? t.hover : "transparent"
                border.width: lbDrop.containsDrag ? 2 : 0; border.color: t.acento
                Image { id: icB; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; sourceSize: Qt.size(40, 40)
                        source: "image://icones/" + lb.modelData.icone }
                Text { anchors.left: icB.right; anchors.leftMargin: 10; anchors.right: tamB.left; anchors.rightMargin: 10
                       anchors.verticalCenter: parent.verticalCenter
                       text: lb.modelData.nome; elide: Text.ElideMiddle; font.pixelSize: 13
                       color: lb.marcado && janela.lado === "B" ? t.acentoTexto : t.texto }
                Text { id: tamB; anchors.right: dataB.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                       width: 70; horizontalAlignment: Text.AlignRight
                       text: lb.modelData.tamanho; font.pixelSize: 11.5
                       color: lb.marcado && janela.lado === "B" ? t.acentoTexto : t.texto3 }
                Text { id: dataB; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                       width: Math.min(118, listaB.width * 0.24); elide: Text.ElideRight
                       text: lb.modelData.data; font.pixelSize: 11.5
                       color: lb.marcado && janela.lado === "B" ? t.acentoTexto : t.texto3 }
                DropArea {
                    id: lbDrop
                    anchors.fill: parent
                    enabled: lb.modelData.pasta
                    keys: ["text/uri-list"]
                    onDropped: (d) => { pe.bb.largarEm(lb.index, d.urls.map(u => u.toString()).join("\n"), d.source !== null && d.action === Qt.MoveAction); d.acceptProposedAction() }
                }
                MouseArea {
                    id: rlb
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    property real px: 0; property real py: 0
                    property bool arrastou: false
                    onPressed: (m) => {
                        janela.lado = "B"; listaB.forceActiveFocus();
                        arrastou = false; px = m.x; py = m.y;
                        if (m.button === Qt.RightButton) {
                            if (!lb.marcado) { pe.bb.selecionar(lb.index, false); janela.ancoraB = lb.index; }
                            menuB.indice = lb.index; menuB.popup(); return;
                        }
                        if (m.modifiers & Qt.ControlModifier) { pe.bb.selecionar(lb.index, true); janela.ancoraB = lb.index; }
                        else if (m.modifiers & Qt.ShiftModifier && janela.ancoraB >= 0) pe.bb.selecionarIntervalo(janela.ancoraB, lb.index);
                        else if (!lb.marcado) { pe.bb.selecionar(lb.index, false); janela.ancoraB = lb.index; }
                    }
                    onPositionChanged: (m) => {
                        if (!pressed || arrastou || !(m.buttons & Qt.LeftButton)) return;
                        if (Math.abs(m.x - px) + Math.abs(m.y - py) > 10) { arrastou = true; arrastoB.comecar(lb.modelData.icone); }
                    }
                    onReleased: (m) => {
                        if (!arrastou && m.button === Qt.LeftButton && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) && pe.sel.length > 1)
                            { pe.bb.selecionar(lb.index, false); janela.ancoraB = lb.index; }
                    }
                    onDoubleClicked: (m) => { if (m.button === Qt.LeftButton) pe.bb.abrir(lb.index) }
                }
            }
            // largar no vazio da lista: para a pasta deste painel
            DropArea {
                z: -1
                anchors.fill: parent
                keys: ["text/uri-list"]
                onDropped: (d) => { pe.bb.largarAqui(d.urls.map(u => u.toString()).join("\n"), d.source !== null && d.action === Qt.MoveAction); d.acceptProposedAction() }
            }
            // clique no vazio: tira a seleção; botão direito: o menu da pasta
            MouseArea {
                z: -1
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: (m) => {
                    janela.lado = "B"; listaB.forceActiveFocus();
                    if (listaB.indexAt(m.x + listaB.contentX, m.y + listaB.contentY) >= 0) { m.accepted = false; return; }
                    pe.bb.limparSelecao();
                    if (m.button === Qt.RightButton) menuFundoB.popup();
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter; y: 60
                visible: pe.itens.length === 0
                text: "Esta pasta está vazia."; color: t.texto3; font.pixelSize: 13
            }
        }

        Rectangle {
            id: rodapeB
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.leftMargin: 1
            height: 28
            color: t.barra
            Rectangle { width: parent.width; height: 1; color: t.linha }
            Text { x: 14; anchors.verticalCenter: parent.verticalCenter
                   text: pe.bb ? (pe.sel.length ? pe.sel.length + " escolhido(s) de " + pe.itens.length : pe.bb.resumo) : ""
                   color: t.texto3; font.pixelSize: 11.5 }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                   text: "arraste para o outro lado · Ctrl ao largar = copiar"; color: t.texto3; font.pixelSize: 11 }
        }

        // arrastar a partir deste painel
        Item {
            id: arrastoB
            width: 72; height: 72
            visible: false
            property string icone: ""
            property int quantos: 1
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
            Drag.proposedAction: Qt.MoveAction
            Drag.imageSource: icone ? "image://arrasto/" + encodeURIComponent(icone + "|" + quantos) : ""
            Drag.hotSpot.x: 20; Drag.hotSpot.y: 20
            function comecar(ic) {
                icone = ic;
                quantos = Math.max(1, pe.sel.length);
                const u = pe.bb.urlsDaSelecao();
                if (!u) return;
                Drag.mimeData = { "text/uri-list": u.split("\n").join("\r\n") + "\r\n", "text/plain": u };
                Drag.active = true;
                Drag.active = false;
            }
        }

        MenuW {
            id: menuB
            property int indice: -1
            readonly property var it: indice >= 0 && indice < pe.itens.length ? pe.itens[indice] : null
            ItemMenuW { text: "Abrir"; atalho: "Enter"; onTriggered: pe.bb.abrir(menuB.indice) }
            ItemMenuW { text: "Abrir no painel da esquerda"; visible: !!menuB.it && menuB.it.pasta; onTriggered: arquivos.entrar(menuB.it.caminho) }
            ItemMenuW { text: "Mudar o nome"; atalho: "F2"; onTriggered: renomearB.abrirPara(menuB.indice) }
            ItemMenuW { text: "Mover para a Lixeira"; atalho: "Delete"; onTriggered: pe.bb.apagarSelecao(false) }
            SepW {}
            ItemMenuW { text: "Copiar para o painel da esquerda"; atalho: "←"; enabled: arquivos.pagina === ""; onTriggered: pe.bb.enviarSelecaoPara(arquivos.caminho, false) }
            ItemMenuW { text: "Mover para o painel da esquerda"; enabled: arquivos.pagina === ""; onTriggered: pe.bb.enviarSelecaoPara(arquivos.caminho, true) }
            SepW {}
            ItemMenuW { text: "Cortar"; atalho: "Ctrl+X"; onTriggered: pe.bb.copiarSelecao(true) }
            ItemMenuW { text: "Copiar"; atalho: "Ctrl+C"; onTriggered: pe.bb.copiarSelecao(false) }
            ItemMenuW { text: "Colar dentro da pasta"; visible: !!menuB.it && menuB.it.pasta && pe.bb.podeColar; onTriggered: pe.bb.colarEm(menuB.it.caminho) }
            SepW {}
            ItemMenuW { text: "Copiar como caminho"; onTriggered: pe.bb.copiarCaminho() }
            ItemMenuW { text: "Abrir no Terminal"; visible: !!menuB.it && menuB.it.pasta; onTriggered: pe.bb.abrirTerminal(menuB.it.caminho) }
            ItemMenuW { text: "Compactar para arquivo ZIP"; onTriggered: pe.bb.comprimir() }
            SepW {}
            ItemMenuW { text: "Eliminar permanentemente"; atalho: "Shift+Del"; onTriggered: pe.bb.apagarSelecao(true) }
        }
        MenuW {
            id: menuFundoB
            ItemMenuW { text: "Colar"; atalho: "Ctrl+V"; enabled: !!pe.bb && pe.bb.podeColar; onTriggered: pe.bb.colar() }
            ItemMenuW { text: "Nova pasta"; onTriggered: renomearB.novaPasta() }
            SepW {}
            ItemMenuW { text: "Selecionar tudo"; atalho: "Ctrl+A"; onTriggered: pe.bb.selecionarTudo() }
            ItemMenuW { text: "Atualizar"; onTriggered: pe.bb.recarregar() }
            ItemMenuW { text: "Abrir no Terminal"; onTriggered: pe.bb.abrirTerminal("") }
            ItemMenuW { text: "Abrir esta pasta no painel da esquerda"; onTriggered: arquivos.entrar(pe.bb.caminho) }
        }
        // mudar o nome / nova pasta neste painel
        Popup {
            id: renomearB
            property int indice: -1
            property bool nova: false
            function abrirPara(i) { if (i < 0) return; indice = i; nova = false; campoB.text = pe.itens[i].nome; open(); campoB.forceActiveFocus(); campoB.selectAll() }
            function novaPasta() { indice = -1; nova = true; campoB.text = "Nova pasta"; open(); campoB.forceActiveFocus(); campoB.selectAll() }
            function aceitar() {
                const n = campoB.text.trim();
                if (n && nova) pe.bb.criarPastaCom(n);
                else if (n && indice >= 0) pe.bb.renomear(indice, n);
                close();
            }
            x: (pe.width - width) / 2; y: 70
            width: Math.min(380, pe.width - 40)
            modal: true; focus: true
            padding: 14
            background: Rectangle { radius: 12; color: t.menu; border.width: 0.5; border.color: t.menuBorda }
            contentItem: Column {
                spacing: 10
                Text { text: renomearB.nova ? "Nova pasta" : "Mudar o nome"; color: t.texto; font.pixelSize: 14; font.weight: Font.DemiBold }
                Rectangle {
                    width: parent.width; height: 34; radius: 8
                    color: t.campo; border.width: 2; border.color: t.acentoAnel
                    TextInput { id: campoB; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter; clip: true
                                color: t.texto; selectionColor: t.acento; selectedTextColor: t.acentoTexto
                                font.pixelSize: 13; font.family: t.letra
                                onAccepted: renomearB.aceitar()
                                Keys.onEscapePressed: renomearB.close() }
                }
            }
        }
    }
