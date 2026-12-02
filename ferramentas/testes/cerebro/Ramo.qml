// CarinaeOS — Cérebro: um ramo da árvore (site, domínio, ficheiro, janela do terminal, comando).
import QtQuick

Column {
    id: ramo
    property var j                  // a janela (cores e o que está aberto)
    property var no
    property bool ultimo: false
    property int nivel: 0
    readonly property bool temFilhos: no.filhos.length > 0
    readonly property bool abertoR: j.aberto(no.id)

    Item {
        width: parent.width; height: 46
        // as linhas da árvore
        Rectangle { x: 0; y: 0; width: 2; height: ramo.ultimo ? 23 : parent.height; color: ramo.j.linha }
        Rectangle { x: 0; y: 22; width: 18; height: 2; color: ramo.j.linha }
        Rectangle {
            x: 22; y: 3; width: parent.width - 22; height: 40; radius: 10
            color: maRamo.containsMouse ? ramo.j.cartaoHover : "transparent"
            border.width: maRamo.containsMouse ? 1 : 0; border.color: ramo.j.linha
            MouseArea {
                id: maRamo
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: ramo.temFilhos ? ramo.j.alternar(ramo.no.id) : cerebro.abrir(ramo.no)
            }
            Text {
                x: 10; width: 40; anchors.verticalCenter: parent.verticalCenter
                text: ramo.no.hora; color: ramo.j.suave; font.pixelSize: 11
            }
            // os sites ganham uma bolinha com a letra e uma cor só deles
            Rectangle {
                x: 52; anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: 12
                visible: ramo.no.letra !== ""
                color: ramo.j.corDe(ramo.no.tipo === "dominio" ? ramo.no.titulo : (ramo.no.sub.split("/")[2] || ramo.no.titulo))
                Text { anchors.centerIn: parent; text: ramo.no.letra; color: "white"; font.pixelSize: 12; font.weight: Font.Bold }
            }
            Image {
                x: 54; anchors.verticalCenter: parent.verticalCenter
                visible: ramo.no.letra === ""
                width: 20; height: 20; sourceSize: Qt.size(40, 40)
                source: ramo.no.letra === "" ? "image://icone/" + ramo.no.icone : ""
            }
            Column {
                x: 86; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 86 - 120
                spacing: 1
                Text {
                    width: parent.width; elide: Text.ElideRight; text: ramo.no.titulo; textFormat: Text.PlainText
                    color: ramo.j.texto; font.pixelSize: 13
                    font.family: ramo.no.tipo === "comando" ? "monospace" : "Inter"
                    font.weight: ramo.temFilhos ? Font.DemiBold : Font.Normal
                }
                Text { width: parent.width; elide: Text.ElideMiddle; text: ramo.no.sub; textFormat: Text.PlainText; color: ramo.j.suave; font.pixelSize: 11 }
            }
            Row {
                anchors.right: setaR.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                visible: maRamo.containsMouse || maCop.containsMouse || maAbr.containsMouse
                Rectangle {
                    visible: ramo.no.tipo === "site" || ramo.no.tipo === "comando" || ramo.no.tipo === "ficheiro"
                    height: 24; width: tCop.width + 18; radius: 12
                    color: maCop.containsMouse ? ramo.j.realceSuave : "transparent"
                    Text { id: tCop; anchors.centerIn: parent; text: "Copiar"; font.pixelSize: 11; color: ramo.j.suave }
                    MouseArea { id: maCop; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.copiar(ramo.no.alvo) }
                }
                Rectangle {
                    height: 24; width: tAbr.width + 20; radius: 12
                    color: maAbr.containsMouse ? ramo.j.realce : ramo.j.realceSuave
                    Text { id: tAbr; anchors.centerIn: parent; text: ramo.no.tipo === "comando" ? "Abrir aqui" : "Abrir"; font.pixelSize: 11; font.weight: Font.Medium; color: maAbr.containsMouse ? "white" : ramo.j.realce }
                    MouseArea { id: maAbr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cerebro.abrir(ramo.no) }
                }
            }
            Text {
                id: setaR
                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                width: 10
                text: ramo.temFilhos ? "›" : ""; font.pixelSize: 18; color: ramo.j.suave
                rotation: ramo.abertoR ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
        }
    }
    // os netos (as páginas de um site, os comandos de uma janela)
    Item {
        visible: ramo.abertoR
        width: parent.width; height: visible ? netos.height : 0
        Rectangle { x: 0; y: 0; width: 2; height: parent.height; color: ramo.j.linha; visible: !ramo.ultimo }
        Column {
            id: netos
            x: 40; width: parent.width - 40
            Repeater {
                model: ramo.abertoR ? ramo.no.filhos : []
                delegate: Loader {
                    required property var modelData
                    required property int index
                    width: netos.width
                    Component.onCompleted: setSource("Ramo.qml", { j: ramo.j, no: modelData, nivel: ramo.nivel + 1,
                                                                   ultimo: index === ramo.no.filhos.length - 1, width: netos.width })
                }
            }
        }
    }
}
