    // ======================================================================================================
    // aspeto Carinae: ver o ficheiro na metade da direita (um clique)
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
                        color: t.texto3; font.pixelSize: 12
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
                    Text { id: txtAbrir; anchors.centerIn: parent; text: "Abrir"; color: t.acentoTexto; font.pixelSize: 13; font.weight: Font.DemiBold }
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
                    font.family: "monospace"; font.pixelSize: 13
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
