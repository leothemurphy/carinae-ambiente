// CarinaeOS - Juntar discos (a janela). Nada é formatado: em cada partição cria-se só a pasta CarinaeOS-Juntos.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: janela
    width: 820; height: 640
    minimumWidth: 640; minimumHeight: 480
    visible: true
    title: "Juntar discos"
    color: c.fundo

    QtObject {
        id: c
        readonly property color fundo: "#f6f6f8"
        readonly property color cartao: "#ffffff"
        readonly property color linha: "#e3e3e8"
        readonly property color texto: "#1d1d1f"
        readonly property color texto2: "#6e6e73"
        readonly property color roxo: "#7c4dff"
        readonly property color roxoClaro: "#efe9ff"
        readonly property color perigo: "#d70015"
        readonly property color aviso: "#b25000"
    }
    font.family: "Inter"
    font.pixelSize: 14

    property string ecra: "lista"            // lista | novo
    property var escolhidas: []
    function alternar(n) {
        const l = escolhidas.slice(); const i = l.indexOf(n);
        if (i >= 0) l.splice(i, 1); else l.push(n);
        escolhidas = l;
    }
    readonly property var partesEscolhidas: juntar.partes.filter(p => escolhidas.indexOf(p.nome) >= 0)
    readonly property bool temExternos: partesEscolhidas.some(p => p.externo)

    Connections {
        target: juntar
        function onFeito(o) { janela.ecra = "lista"; janela.escolhidas = []; campoNome.text = "" }
    }

    component Botao: Rectangle {
        id: b
        property string texto
        property bool destaque: false
        property bool perigo: false
        property bool ativo: true
        signal clicado()
        implicitWidth: Math.max(110, tb.implicitWidth + 32); implicitHeight: 36
        radius: 8
        opacity: ativo ? 1 : 0.45
        color: destaque ? (perigo ? c.perigo : c.roxo) : (rb.containsMouse ? "#ececf0" : c.cartao)
        border.width: destaque ? 0 : 1; border.color: c.linha
        Text { id: tb; anchors.centerIn: parent; text: b.texto; color: b.destaque ? "white" : c.texto; font.pixelSize: 14; font.weight: Font.Medium }
        MouseArea { id: rb; anchors.fill: parent; hoverEnabled: true; enabled: b.ativo && !juntar.ocupado; cursorShape: Qt.PointingHandCursor; onClicked: b.clicado() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 26
        spacing: 14

        ColumnLayout {
            spacing: 2
            Text { text: janela.ecra === "lista" ? "Juntar discos" : "Juntar discos novos"; font.pixelSize: 22; font.weight: Font.DemiBold; color: c.texto }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WordWrap; color: c.texto2
                text: janela.ecra === "lista"
                      ? "Várias partições aparecem como um só disco no Documentos. Nada é formatado e cada ficheiro fica inteiro numa das partições: se um disco avariar, os outros continuam legíveis."
                      : "Escolha as partições. Em cada uma é criada só a pasta «CarinaeOS-Juntos» — o que já lá está não é tocado. Só aparecem as que se podem juntar: as que têm sistemas (CarinaeOS, Windows, Linux, macOS) ficam de fora."
            }
        }

        Rectangle {
            visible: juntar.erro !== ""
            Layout.fillWidth: true; implicitHeight: txErro.implicitHeight + 20
            radius: 8; color: "#fff0f0"; border.width: 1; border.color: "#ffc9c9"
            Text { id: txErro; anchors.fill: parent; anchors.margins: 10; text: juntar.erro; color: c.perigo; wrapMode: Text.WordWrap }
        }
        Text { visible: juntar.ocupado; text: juntar.passo || "A trabalhar…"; color: c.roxo }

        // ---- os discos juntos que já existem ---------------------------------------------------------
        ListView {
            visible: janela.ecra === "lista"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 10
            model: juntar.juntos
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 96
                radius: 10; color: c.cartao; border.width: 1; border.color: c.linha
                RowLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 3
                        Text { text: modelData.nome; font.pixelSize: 17; font.weight: Font.DemiBold; color: c.texto }
                        Text { text: modelData.montado ? (modelData.tamanho + " no total · " + modelData.livreTexto + " livres") : "Não está montado"; color: c.texto2 }
                        Text { text: "Partições: " + modelData.lista; color: c.texto2; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { visible: (modelData.faltam || []).length > 0; color: c.aviso
                               text: "Falta ligar: " + (modelData.faltam || []).join(", ") + " (os ficheiros desses discos não aparecem)" }
                    }
                    Botao { texto: "Abrir"; ativo: modelData.montado; onClicado: juntar.abrir(modelData.ponto) }
                    Botao { texto: "Desfazer…"; onClicado: { confirmarDesfazer.nome = modelData.nome; confirmarDesfazer.open() } }
                }
            }
            Text {
                anchors.centerIn: parent; width: parent.width - 60
                visible: juntar.juntos.length === 0
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: c.texto2
                text: "Ainda não há discos juntos.\nCarregue em «Juntar discos novos» para escolher as partições."
            }
        }

        // ---- escolher as partições --------------------------------------------------------------------
        ColumnLayout {
            visible: janela.ecra === "novo"
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 10
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 6
                model: juntar.partes
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool marcada: janela.escolhidas.indexOf(modelData.nome) >= 0
                    width: ListView.view.width; height: 58
                    radius: 8
                    opacity: modelData.pode ? 1 : 0.55
                    color: marcada ? c.roxoClaro : c.cartao
                    border.width: marcada ? 2 : 1; border.color: marcada ? c.roxo : c.linha
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 12
                        Rectangle {
                            width: 20; height: 20; radius: 5; visible: modelData.pode
                            color: parent.parent.marcada ? c.roxo : "transparent"; border.width: parent.parent.marcada ? 0 : 2; border.color: c.texto2
                            Text { anchors.centerIn: parent; text: "✓"; color: "white"; visible: parent.parent.parent.marcada }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: (modelData.etiqueta || modelData.nome) + "  —  " + modelData.tamanho + (modelData.livreTexto ? " (" + modelData.livreTexto + ")" : "")
                                   font.weight: Font.Medium; color: c.texto }
                            Text {
                                color: modelData.pode ? c.texto2 : c.perigo; elide: Text.ElideRight; Layout.fillWidth: true
                                text: modelData.pode
                                      ? (modelData.nome + " · " + modelData.fs.toUpperCase() + " · " + (modelData.disco || "") + (modelData.externo ? " · disco externo (USB)" : "")
                                         )
                                      : (modelData.nome + " · " + modelData.motivo)
                            }
                        }
                    }
                    MouseArea { anchors.fill: parent; enabled: modelData.pode; cursorShape: Qt.PointingHandCursor; onClicked: janela.alternar(modelData.nome) }
                }
            }
            Text {
                visible: !juntar.ocupado && juntar.partes.length === 0
                Layout.fillWidth: true; wrapMode: Text.WordWrap; color: c.texto2
                text: "Não há partições livres para juntar (as que têm sistemas ou já estão num disco junto ficam de fora)."
            }
            Text {
                visible: janela.temExternos; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: c.aviso
                text: "Escolheu um disco externo (USB): quando não estiver ligado, o disco junto mostra só os ficheiros dos outros."
            }
            RowLayout {
                spacing: 10
                Text { text: "Nome do disco junto:"; color: c.texto }
                TextField {
                    id: campoNome
                    Layout.preferredWidth: 260; Layout.preferredHeight: 36
                    placeholderText: "ex.: Arquivo"
                    font.pixelSize: 14
                    background: Rectangle { radius: 8; color: c.cartao; border.width: campoNome.activeFocus ? 2 : 1; border.color: campoNome.activeFocus ? c.roxo : c.linha }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true; spacing: 10
            Botao { texto: "Voltar"; visible: janela.ecra === "novo"; onClicado: { janela.ecra = "lista"; janela.escolhidas = [] } }
            Botao { texto: "Atualizar"; onClicado: juntar.atualizar() }
            Item { Layout.fillWidth: true }
            Botao { texto: "Juntar discos novos"; destaque: true; visible: janela.ecra === "lista"; onClicado: { juntar.atualizar(); janela.ecra = "novo" } }
            Botao { texto: "Juntar"; destaque: true; visible: janela.ecra === "novo"
                    ativo: janela.escolhidas.length >= 2 && campoNome.text.trim() !== ""
                    onClicado: confirmarJuntar.open() }
        }
    }

    // ---- confirmações ---------------------------------------------------------------------------------
    Dialog {
        id: confirmarJuntar
        anchors.centerIn: parent; width: 520; modal: true
        title: "Juntar estas partições?"
        contentItem: Text {
            wrapMode: Text.WordWrap; color: c.texto
            text: "Vai ser criado o disco «" + campoNome.text.trim() + "» com:\n\n"
                  + janela.partesEscolhidas.map(p => "  • " + (p.etiqueta || p.nome) + " (" + p.nome + ", " + p.tamanho + ")").join("\n")
                  + "\n\nO que muda: em cada partição aparece a pasta «CarinaeOS-Juntos»; o ficheiro dos discos do arranque "
                  + "(/etc/fstab) ganha as linhas para montar tudo sozinho (fica guardada uma cópia). Nada é formatado nem apagado."
        }
        footer: RowLayout {
            spacing: 10
            Item { Layout.fillWidth: true }
            Botao { texto: "Cancelar"; onClicado: confirmarJuntar.close() }
            Botao { texto: "Juntar"; destaque: true; onClicado: { confirmarJuntar.close(); juntar.criar(campoNome.text.trim(), janela.escolhidas) } }
            Item { width: 6 }
        }
    }
    Dialog {
        id: confirmarDesfazer
        property string nome: ""
        anchors.centerIn: parent; width: 480; modal: true
        title: "Desfazer «" + nome + "»?"
        contentItem: Text {
            wrapMode: Text.WordWrap; color: c.texto
            text: "O disco junto deixa de aparecer. Os ficheiros não são apagados: ficam em cada partição, na pasta «CarinaeOS-Juntos»."
        }
        footer: RowLayout {
            spacing: 10
            Item { Layout.fillWidth: true }
            Botao { texto: "Cancelar"; onClicado: confirmarDesfazer.close() }
            Botao { texto: "Desfazer"; destaque: true; perigo: true; onClicado: { confirmarDesfazer.close(); juntar.desfazer(confirmarDesfazer.nome) } }
            Item { width: 6 }
        }
    }
}
