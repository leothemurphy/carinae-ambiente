// CarinaeOS — Cérebro: o histórico do computador em árvore, numa linha do tempo.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window

ApplicationWindow {
    id: janela
    width: 1000
    height: 760
    minimumWidth: 640
    minimumHeight: 460
    visible: true
    title: "Cérebro"

    property bool escuro: cerebro.temaEscuro()
    readonly property color fundo: escuro ? "#14121d" : "#f5f3fa"
    readonly property color cartao: escuro ? "#1f1c2b" : "#ffffff"
    readonly property color cartaoHover: escuro ? "#28243a" : "#f8f5ff"
    readonly property color linha: escuro ? "#34304a" : "#e4def3"
    readonly property color texto: escuro ? "#eeedf6" : "#221f36"
    readonly property color suave: escuro ? "#a19cb8" : "#6e6987"
    readonly property color realce: escuro ? "#b39bff" : "#7c4dff"
    readonly property color realceSuave: escuro ? Qt.rgba(0.70, 0.60, 1, 0.16) : Qt.rgba(0.49, 0.30, 1, 0.09)

    // o que está aberto na árvore (por id); "versao" faz as ligações relerem
    property var abertos: ({})
    property int versao: 0
    function aberto(id) { return versao >= 0 && abertos[id] === true }
    function alternar(id) { abertos[id] = !abertos[id]; versao++ }

    function corDe(t) {
        var h = 0
        for (var i = 0; i < t.length; i++) h = (h * 31 + t.charCodeAt(i)) % 360
        return Qt.hsla(h / 360, 0.55, escuro ? 0.62 : 0.55, 1)
    }

    color: fundo
    font.family: "Inter"

    Shortcut { sequence: "Ctrl+F"; onActivated: procura.forceActiveFocus() }
    Shortcut { sequence: "Esc"; onActivated: procura.text !== "" ? procura.text = "" : janela.close() }
    Shortcut { sequence: "F5"; onActivated: cerebro.recarregar() }

    // ------------------------------------------------------------------ cabeçalho
    Rectangle {
        id: cabeca
        width: parent.width
        height: 132
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: escuro ? "#221b3d" : "#ece6ff" }
                GradientStop { position: 1; color: janela.fundo }
            }
        }
        Row {
            x: 28; y: 22
            spacing: 14
            Image { source: "image://icone/carinaeos-cerebro"; width: 46; height: 46; sourceSize: Qt.size(92, 92) }
            Column {
                spacing: 2
                Text { text: "Cérebro"; color: janela.texto; font.pixelSize: 24; font.weight: Font.DemiBold }
                Text {
                    text: cerebro.aCarregar ? "A juntar o que fez…" : (cerebro.resumo || "O que fez no computador")
                    color: janela.suave; font.pixelSize: 13
                }
            }
        }
        // gravar / pausa
        Rectangle {
            id: botaoPausa
            anchors.right: parent.right; anchors.rightMargin: 28; y: 28
            height: 32; width: rotPausa.width + 40; radius: 16
            color: cerebro.pausado ? (escuro ? "#3a3326" : "#fff3dc") : janela.realceSuave
            Rectangle {
                id: pontoRec
                x: 14; anchors.verticalCenter: parent.verticalCenter
                width: 9; height: 9; radius: 5
                color: cerebro.pausado ? "#e0a030" : "#e5484d"
                SequentialAnimation on opacity {
                    running: !cerebro.pausado; loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Text {
                id: rotPausa
                x: 30; anchors.verticalCenter: parent.verticalCenter
                text: cerebro.pausado ? "Em pausa — retomar" : "A gravar — pausar"
                color: janela.texto; font.pixelSize: 12; font.weight: Font.Medium
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.alternarPausa() }
        }
        Text {
            anchors.right: botaoPausa.left; anchors.rightMargin: 16; anchors.verticalCenter: botaoPausa.verticalCenter
            text: "Apagar histórico"
            color: maApagar.containsMouse ? "#e5484d" : janela.suave
            font.pixelSize: 12
            MouseArea { id: maApagar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: confirmar.open() }
        }

        // procurar + período
        Row {
            x: 28; y: 84
            spacing: 12
            Rectangle {
                width: Math.max(200, Math.min(420, janela.width - 560)); height: 36; radius: 18
                color: janela.cartao
                border.width: procura.activeFocus ? 2 : 1
                border.color: procura.activeFocus ? janela.realce : janela.linha
                Image { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: "image://icone/edit-find"; opacity: 0.6 }
                TextField {
                    id: procura
                    x: 34; width: parent.width - 44; height: parent.height
                    background: null
                    color: janela.texto; font.pixelSize: 13
                    placeholderText: "Procurar no Cérebro (site, ficheiro, comando…)"
                    placeholderTextColor: janela.suave
                    onTextChanged: cerebro.procurar(text)
                }
            }
            Rectangle {
                height: 36; radius: 18; width: tOrdem.width + 28
                color: maOrdem.containsMouse ? janela.cartaoHover : janela.cartao; border.width: 1; border.color: janela.linha
                Text { id: tOrdem; anchors.centerIn: parent; text: cerebro.recentesPrimeiro ? "↓ Mais recentes primeiro" : "↓ Pela ordem do dia"; color: janela.texto; font.pixelSize: 12 }
                MouseArea { id: maOrdem; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.alternarOrdem() }
            }
            Rectangle {
                height: 36; radius: 18; width: periodos.width + 8
                color: janela.cartao; border.width: 1; border.color: janela.linha
                Row {
                    id: periodos
                    x: 4; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: [12, 24, 48, 72]
                        Rectangle {
                            width: 58; height: 28; radius: 14
                            color: cerebro.horas === modelData ? janela.realce : "transparent"
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Text {
                                anchors.centerIn: parent
                                text: modelData + " h"
                                color: cerebro.horas === modelData ? "white" : janela.texto
                                font.pixelSize: 12; font.weight: Font.Medium
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.definirHoras(modelData) }
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------ a linha do tempo
    Flickable {
        id: rolo
        anchors.top: cabeca.bottom; anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: lista.height + 60
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        // a linha vertical do tempo
        Rectangle {
            x: 101; y: 0; width: 2; height: lista.height
            visible: cerebro.blocos.length > 0
            gradient: Gradient {
                GradientStop { position: 0; color: janela.realce }
                GradientStop { position: 1; color: Qt.rgba(janela.realce.r, janela.realce.g, janela.realce.b, 0.05) }
            }
        }

        Column {
            id: lista
            width: parent.width
            spacing: 0
            Repeater {
                model: cerebro.blocos
                delegate: Column {
                    id: bloco
                    required property var modelData
                    required property int index
                    readonly property bool novoDia: index === 0 || cerebro.blocos[index - 1].dia !== modelData.dia
                    readonly property bool abertoB: janela.aberto(modelData.id)
                    width: lista.width

                    // dia
                    Item {
                        visible: bloco.novoDia
                        width: parent.width; height: visible ? 44 : 0
                        Rectangle {
                            x: 60; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4
                            height: 24; radius: 12; width: tDia.width + 24
                            color: janela.realce
                            Text { id: tDia; anchors.centerIn: parent; text: bloco.modelData.dia; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                    }

                    // o bloco: uma aplicação
                    Item {
                        width: parent.width; height: 74
                        Text {
                            x: 24; width: 62; horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: bloco.modelData.hora
                            color: janela.suave; font.pixelSize: 13; font.weight: Font.Medium
                        }
                        Rectangle {
                            x: 95; anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14; radius: 7
                            color: janela.fundo; border.width: 3; border.color: janela.realce
                        }
                        Rectangle {
                            id: cartaoBloco
                            x: 126; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 126 - 28; height: 62; radius: 14
                            color: maBloco.containsMouse ? janela.cartaoHover : janela.cartao
                            border.width: 1; border.color: bloco.abertoB ? Qt.rgba(janela.realce.r, janela.realce.g, janela.realce.b, 0.5) : janela.linha
                            Behavior on color { ColorAnimation { duration: 120 } }
                            MouseArea {
                                id: maBloco
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: if (bloco.modelData.filhos.length) janela.alternar(bloco.modelData.id); else cerebro.abrir(bloco.modelData)
                            }
                            Image {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                width: 36; height: 36; sourceSize: Qt.size(72, 72)
                                source: "image://icone/" + bloco.modelData.icone
                            }
                            Column {
                                x: 62; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 62 - 140
                                spacing: 3
                                Text { width: parent.width; elide: Text.ElideRight; text: bloco.modelData.titulo; color: janela.texto; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { width: parent.width; elide: Text.ElideRight; text: bloco.modelData.sub; color: janela.suave; font.pixelSize: 12 }
                            }
                            Rectangle {
                                anchors.right: seta.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                visible: maBloco.containsMouse || maAbrirB.containsMouse
                                height: 28; width: tAbrirB.width + 24; radius: 14
                                color: maAbrirB.containsMouse ? janela.realce : janela.realceSuave
                                Text { id: tAbrirB; anchors.centerIn: parent; text: "Abrir"; font.pixelSize: 12; font.weight: Font.Medium; color: maAbrirB.containsMouse ? "white" : janela.realce }
                                MouseArea { id: maAbrirB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.abrir(bloco.modelData) }
                            }
                            Text {
                                id: seta
                                anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
                                visible: bloco.modelData.filhos.length > 0
                                text: "›"; font.pixelSize: 22; color: janela.suave
                                rotation: bloco.abertoB ? 90 : 0
                                Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    // os ramos (o que se fez dentro da aplicação)
                    Column {
                        visible: bloco.abertoB
                        x: 150
                        width: parent.width - 150 - 28
                        Repeater {
                            model: bloco.abertoB ? bloco.modelData.filhos : []
                            delegate: Ramo { required property var modelData; required property int index; j: janela; no: modelData; ultimo: index === bloco.modelData.filhos.length - 1; nivel: 0; width: parent.width }
                        }
                        Item { width: 1; height: 8 }
                    }
                }
            }
        }

        // vazio / a carregar
        Column {
            visible: cerebro.blocos.length === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: 80; spacing: 10
            width: Math.min(480, janela.width - 60)
            Image { anchors.horizontalCenter: parent.horizontalCenter; source: "image://icone/carinaeos-cerebro"; width: 72; height: 72; sourceSize: Qt.size(144, 144); opacity: 0.8 }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: cerebro.aCarregar ? "A juntar o que fez…" : (procura.text ? "Nada encontrado com “" + procura.text + "”." : "Ainda não há nada aqui.")
                color: janela.texto; font.pixelSize: 16; font.weight: Font.DemiBold
            }
            Text {
                visible: !cerebro.aCarregar && !procura.text
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: "O Cérebro anota as aplicações que abre, os sites, os documentos e os comandos do terminal. Fica tudo só neste computador."
                color: janela.suave; font.pixelSize: 13
            }
        }
    }

    // ------------------------------------------------------------------ avisos e confirmação
    Rectangle {
        id: aviso
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - (mostrar ? 70 : -10)
        property bool mostrar: false
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        height: 40; radius: 20; width: tAviso.width + 40
        color: escuro ? "#2d2843" : "#2a2540"
        Text { id: tAviso; anchors.centerIn: parent; color: "white"; font.pixelSize: 13 }
        Timer { id: tempoAviso; interval: 3500; onTriggered: aviso.mostrar = false }
    }
    Connections {
        target: cerebro
        function onAviso(t) { tAviso.text = t; aviso.mostrar = true; tempoAviso.restart() }
    }

    Popup {
        id: confirmar
        anchors.centerIn: parent
        width: 420; height: 190; modal: true; padding: 24
        background: Rectangle { radius: 16; color: janela.cartao; border.width: 1; border.color: janela.linha }
        Column {
            width: parent.width; spacing: 10
            Text { text: "Apagar o histórico do Cérebro?"; color: janela.texto; font.pixelSize: 16; font.weight: Font.DemiBold }
            Text {
                width: parent.width; wrapMode: Text.WordWrap; color: janela.suave; font.pixelSize: 13
                text: "Apaga as aplicações, os documentos abertos e os comandos anotados. O histórico dos navegadores fica nos navegadores (apaga-se lá)."
            }
            Row {
                anchors.right: parent.right; spacing: 10
                Rectangle {
                    height: 34; width: 100; radius: 17; color: janela.realceSuave
                    Text { anchors.centerIn: parent; text: "Cancelar"; color: janela.texto; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: confirmar.close() }
                }
                Rectangle {
                    height: 34; width: 100; radius: 17; color: "#e5484d"
                    Text { anchors.centerIn: parent; text: "Apagar"; color: "white"; font.pixelSize: 13; font.weight: Font.Medium }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { cerebro.apagarTudo(); confirmar.close() } }
                }
            }
        }
    }
}
