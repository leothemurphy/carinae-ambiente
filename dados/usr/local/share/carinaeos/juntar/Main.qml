// CarinaeOS - Juntar discos (a janela). Nada é formatado: em cada partição cria-se só a pasta CarinaeOS-Juntos,
// e lá dentro uma pasta com o nome verdadeiro da partição (o que se guarda nela fica nessa partição).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: janela
    width: 900; height: 700
    minimumWidth: 680; minimumHeight: 520
    visible: true
    title: "Juntar discos"
    color: c.fundo

    QtObject {
        id: c
        readonly property color fundo: "#f4f2f9"
        readonly property color cartao: "#ffffff"
        readonly property color linha: "#e6e2f0"
        readonly property color texto: "#1d1b26"
        readonly property color texto2: "#6d6880"
        readonly property color roxo: "#7c4dff"
        readonly property color roxo2: "#b06bff"
        readonly property color roxoEscuro: "#5a2fd8"
        readonly property color roxoClaro: "#f0eaff"
        readonly property color perigo: "#d70015"
        readonly property color aviso: "#b25000"
        readonly property color avisoFundo: "#fff5e8"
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
    function legivel(n) {
        const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0; n = n || 0;
        while (n >= 1024 && i < u.length - 1) { n /= 1024; i++ }
        return (i < 2 ? n.toFixed(0) : n.toFixed(1)) + " " + u[i];
    }
    readonly property var partesEscolhidas: juntar.partes.filter(p => escolhidas.indexOf(p.nome) >= 0)
    readonly property bool temExternos: partesEscolhidas.some(p => p.externo)
    readonly property real totalEscolhido: partesEscolhidas.reduce((a, p) => a + p.bytes, 0)

    Connections {
        target: juntar
        function onFeito(o) { janela.ecra = "lista"; janela.escolhidas = []; campoNome.text = "" }
    }

    // ---- peças -------------------------------------------------------------------------------------------
    component Botao: Rectangle {
        id: b
        property string texto
        property bool destaque: false
        property bool perigo: false
        property bool ativo: true
        signal clicado()
        implicitWidth: Math.max(110, tb.implicitWidth + 36); implicitHeight: 40
        radius: 10
        opacity: ativo ? 1 : 0.45
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: !b.destaque ? (rb.containsMouse ? "#f1eef8" : c.cartao) : b.perigo ? c.perigo : (rb.containsMouse ? c.roxoEscuro : c.roxo) }
            GradientStop { position: 1; color: !b.destaque ? (rb.containsMouse ? "#f1eef8" : c.cartao) : b.perigo ? "#f0384a" : (rb.containsMouse ? c.roxo : c.roxo2) }
        }
        border.width: destaque ? 0 : 1; border.color: c.linha
        Text { id: tb; anchors.centerIn: parent; text: b.texto; color: b.destaque ? "white" : c.texto; font.pixelSize: 14; font.weight: Font.DemiBold }
        MouseArea { id: rb; anchors.fill: parent; hoverEnabled: true; enabled: b.ativo && !juntar.ocupado; cursorShape: Qt.PointingHandCursor; onClicked: b.clicado() }
    }

    // um disco desenhado (dois pratos e a luz); "junto" mostra três discos empilhados
    component IconeDisco: Rectangle {
        id: ic
        property bool junto: false
        property bool externo: false
        property bool claro: false            // em cima do roxo (branco)
        width: 46; height: 46; radius: 12
        color: claro ? Qt.rgba(1, 1, 1, 0.18) : c.roxoClaro
        Repeater {
            model: ic.junto ? 3 : 1
            Rectangle {
                required property int index
                width: 26; height: ic.junto ? 8 : 18; radius: 3
                x: (ic.width - width) / 2
                y: ic.junto ? 10 + index * 9.5 : (ic.height - height) / 2
                color: ic.claro ? "white" : c.roxo
                Rectangle { width: 4; height: 4; radius: 2; anchors.right: parent.right; anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter; color: ic.claro ? c.roxo : "#7dffb2" }
                Rectangle { visible: !ic.junto; width: 12; height: 2; radius: 1; x: 4; anchors.verticalCenter: parent.verticalCenter
                            color: ic.claro ? c.roxo : Qt.rgba(1, 1, 1, 0.6) }
            }
        }
        Rectangle {
            visible: ic.externo
            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: -4
            width: tu.implicitWidth + 8; height: 15; radius: 7; color: c.aviso
            Text { id: tu; anchors.centerIn: parent; text: "USB"; color: "white"; font.pixelSize: 9; font.weight: Font.Bold }
        }
    }

    // barra de ocupação
    component Barra: Rectangle {
        id: br
        property real valor: 0           // 0..1 (ou -1: não se sabe)
        implicitHeight: 6; radius: 3; color: "#ebe7f3"
        visible: valor >= 0
        Rectangle {
            height: parent.height; radius: 3
            width: Math.max(br.height, br.width * Math.min(1, br.valor))
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: c.roxo }
                GradientStop { position: 1; color: br.valor > 0.9 ? "#ff6a7a" : c.roxo2 }
            }
        }
    }

    // ---- a janela ------------------------------------------------------------------------------------------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 14

        // cabeçalho em roxo, com o ícone dos discos juntos
        Rectangle {
            Layout.fillWidth: true; implicitHeight: cab.implicitHeight + 36
            radius: 16
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: c.roxoEscuro }
                GradientStop { position: 0.55; color: c.roxo }
                GradientStop { position: 1; color: c.roxo2 }
            }
            // círculos de luz, só para enfeitar
            Rectangle { width: 180; height: 180; radius: 90; x: parent.width - 120; y: -70; color: Qt.rgba(1, 1, 1, 0.08) }
            Rectangle { width: 110; height: 110; radius: 55; x: parent.width - 240; y: 40; color: Qt.rgba(1, 1, 1, 0.06) }
            RowLayout {
                id: cab
                anchors.fill: parent; anchors.margins: 18; spacing: 16
                IconeDisco { junto: true; claro: true; width: 56; height: 56; radius: 14 }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    Text { text: janela.ecra === "lista" ? "Juntar discos" : "Escolher as partições"
                           font.pixelSize: 24; font.weight: Font.Bold; color: "white" }
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Qt.rgba(1, 1, 1, 0.88)
                        text: janela.ecra === "lista"
                              ? "Várias partições aparecem como um só disco no Documentos. Nada é formatado, e cada partição tem lá dentro a sua pasta, com o nome dela."
                              : "Só aparecem as partições que se podem juntar — as que têm sistemas (CarinaeOS, Windows, Linux, macOS) ficam de fora. O que já lá está não é tocado."
                    }
                }
            }
        }

        // erro (fica à vista até ao próximo passo)
        Rectangle {
            visible: juntar.erro !== ""
            Layout.fillWidth: true; implicitHeight: txErro.implicitHeight + 24
            radius: 12; color: "#fff0f1"; border.width: 1; border.color: "#ffcdd2"
            RowLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 10
                Rectangle { width: 22; height: 22; radius: 11; color: c.perigo
                            Text { anchors.centerIn: parent; text: "!"; color: "white"; font.weight: Font.Bold } }
                Text { id: txErro; Layout.fillWidth: true; text: juntar.erro; color: c.perigo; wrapMode: Text.WordWrap }
            }
        }

        // ---- os discos juntos que já existem ---------------------------------------------------------
        ListView {
            visible: janela.ecra === "lista"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 12
            model: juntar.juntos
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; implicitHeight: conteudo.implicitHeight + 32
                radius: 14; color: c.cartao; border.width: 1; border.color: c.linha
                RowLayout {
                    id: conteudo
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 16
                    spacing: 16
                    IconeDisco { junto: true; Layout.alignment: Qt.AlignTop }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 7
                        RowLayout {
                            spacing: 10
                            Text { text: modelData.nome; font.pixelSize: 18; font.weight: Font.Bold; color: c.texto }
                            Rectangle {
                                implicitWidth: te.implicitWidth + 16; implicitHeight: 22; radius: 11
                                color: modelData.montado ? "#e7f8ee" : c.avisoFundo
                                Text { id: te; anchors.centerIn: parent; font.pixelSize: 12; font.weight: Font.DemiBold
                                       text: modelData.montado ? "Ligado" : "Não está montado"; color: modelData.montado ? "#13804a" : c.aviso }
                            }
                        }
                        Barra { Layout.fillWidth: true; valor: modelData.uso }
                        Text { visible: modelData.montado; color: c.texto2
                               text: modelData.livreTexto + " livres de " + modelData.tamanho }
                        Flow {
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: modelData.pastas || []
                                Rectangle {
                                    required property string modelData
                                    implicitWidth: tp.implicitWidth + 34; implicitHeight: 26; radius: 13; color: c.roxoClaro
                                    Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 13; height: 10; radius: 2; color: c.roxo
                                                Rectangle { width: 6; height: 3; radius: 1; y: -2; color: c.roxo } }
                                    Text { id: tp; x: 28; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: c.roxoEscuro; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }
                            }
                        }
                        Text { visible: (modelData.faltam || []).length > 0; color: c.aviso; wrapMode: Text.WordWrap; Layout.fillWidth: true
                               text: "Falta ligar: " + (modelData.faltam || []).join(", ") + " — os ficheiros desses discos não aparecem até voltarem." }
                    }
                    ColumnLayout {
                        Layout.alignment: Qt.AlignTop; spacing: 8
                        Botao { texto: "Abrir"; destaque: true; ativo: modelData.montado; Layout.fillWidth: true; onClicado: juntar.abrir(modelData.ponto) }
                        Botao { texto: "Desfazer…"; Layout.fillWidth: true; onClicado: { confirmarDesfazer.nome = modelData.nome; confirmarDesfazer.open() } }
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent; width: Math.min(parent.width - 60, 440)
                visible: juntar.juntos.length === 0 && !juntar.ocupado
                spacing: 12
                IconeDisco { junto: true; Layout.alignment: Qt.AlignHCenter; width: 72; height: 72; radius: 20 }
                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Ainda não há discos juntos"
                       font.pixelSize: 17; font.weight: Font.DemiBold; color: c.texto }
                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: c.texto2
                       text: "Carregue em «Juntar discos novos» para escolher as partições." }
            }
        }

        // ---- escolher as partições --------------------------------------------------------------------
        ListView {
            id: listaPartes
            visible: janela.ecra === "novo"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 8
            model: juntar.partes
            section.property: "disco"
            section.delegate: Item {
                required property string section
                width: ListView.view.width; height: 34
                Text { anchors.left: parent.left; anchors.leftMargin: 4; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                       text: (section || "Disco").toUpperCase(); font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.2; color: c.texto2 }
            }
            delegate: Rectangle {
                id: cartao
                required property var modelData
                readonly property bool marcada: janela.escolhidas.indexOf(modelData.nome) >= 0
                width: ListView.view.width; height: 78
                radius: 14
                color: marcada ? c.roxoClaro : (rato.containsMouse ? "#fbfaff" : c.cartao)
                border.width: marcada ? 2 : 1; border.color: marcada ? c.roxo : (rato.containsMouse ? "#d5cdf0" : c.linha)
                Behavior on color { ColorAnimation { duration: 120 } }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 16; spacing: 14
                    IconeDisco { externo: cartao.modelData.externo }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 4
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Text { text: cartao.modelData.etiqueta || ("Disco " + cartao.modelData.nome); font.pixelSize: 15; font.weight: Font.DemiBold; color: c.texto }
                            Text { text: cartao.modelData.tamanho; color: c.texto2 }
                            Item { Layout.fillWidth: true }
                            Text { text: cartao.modelData.livreTexto; color: c.texto2; font.pixelSize: 12 }
                        }
                        Barra { Layout.fillWidth: true; valor: cartao.modelData.uso }
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight; color: c.texto2; font.pixelSize: 12
                            text: cartao.modelData.nome + " · " + cartao.modelData.fs.toUpperCase()
                                  + (cartao.modelData.externo ? " · disco externo (USB)" : "")
                        }
                    }
                    // a marca de escolhido
                    Rectangle {
                        width: 26; height: 26; radius: 13
                        color: cartao.marcada ? c.roxo : "transparent"
                        border.width: cartao.marcada ? 0 : 2; border.color: "#c4bcdb"
                        Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 14; font.weight: Font.Bold; visible: cartao.marcada }
                    }
                }
                MouseArea { id: rato; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            enabled: !juntar.ocupado; onClicked: janela.alternar(cartao.modelData.nome) }
            }
            ColumnLayout {
                anchors.centerIn: parent; width: Math.min(parent.width - 60, 460)
                visible: !juntar.ocupado && juntar.partes.length === 0
                spacing: 10
                IconeDisco { Layout.alignment: Qt.AlignHCenter; width: 64; height: 64; radius: 18 }
                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: c.texto2
                       text: "Não há partições livres para juntar.\nAs que têm sistemas ou já estão num disco junto ficam de fora." }
            }
        }

        // resumo do que vai ser criado
        Rectangle {
            visible: janela.ecra === "novo"
            Layout.fillWidth: true; implicitHeight: resumo.implicitHeight + 28
            radius: 14; color: c.cartao; border.width: 1; border.color: c.linha
            ColumnLayout {
                id: resumo
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 14
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    Text { text: "Nome do disco junto"; color: c.texto; font.weight: Font.Medium }
                    TextField {
                        id: campoNome
                        Layout.preferredWidth: 250; Layout.preferredHeight: 38
                        placeholderText: "ex.: Arquivo"
                        font.pixelSize: 14; color: c.texto
                        background: Rectangle { radius: 10; color: "#faf9fd"; border.width: campoNome.activeFocus ? 2 : 1; border.color: campoNome.activeFocus ? c.roxo : c.linha }
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        color: janela.escolhidas.length ? c.roxoEscuro : c.texto2; font.weight: Font.DemiBold
                        text: janela.escolhidas.length === 0 ? "Escolha duas ou mais"
                              : janela.escolhidas.length + (janela.escolhidas.length === 1 ? " partição" : " partições") + " · " + janela.legivel(janela.totalEscolhido)
                    }
                }
                Text {
                    visible: janela.escolhidas.length > 0; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: c.texto2; font.pixelSize: 12
                    text: "Lá dentro vai haver uma pasta para cada uma: " + janela.partesEscolhidas.map(p => "«" + (p.etiqueta || "Disco " + p.nome) + "»").join(", ")
                          + ". O que guardar numa dessas pastas fica nessa partição; o que guardar fora delas vai para a que tiver mais espaço."
                }
                Text {
                    visible: janela.temExternos; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: c.aviso; font.pixelSize: 12
                    text: "Escolheu um disco externo (USB): quando não estiver ligado, o disco junto mostra só os ficheiros dos outros."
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

    // a trabalhar: um véu por cima, com o passo em que vai
    Rectangle {
        anchors.fill: parent; visible: juntar.ocupado; color: Qt.rgba(0.96, 0.95, 0.98, 0.82)
        MouseArea { anchors.fill: parent; hoverEnabled: true }
        Rectangle {
            anchors.centerIn: parent; width: 320; height: 130; radius: 16; color: c.cartao; border.width: 1; border.color: c.linha
            ColumnLayout {
                anchors.centerIn: parent; spacing: 12
                BusyIndicator { Layout.alignment: Qt.AlignHCenter; running: juntar.ocupado; implicitWidth: 44; implicitHeight: 44 }
                Text { Layout.alignment: Qt.AlignHCenter; text: juntar.passo || "A trabalhar…"; color: c.roxoEscuro; font.weight: Font.DemiBold }
            }
        }
    }

    // ---- confirmações ---------------------------------------------------------------------------------
    component Caixa: Dialog {
        id: cx
        anchors.centerIn: parent; modal: true; padding: 22; topPadding: 18
        background: Rectangle { radius: 16; color: c.cartao; border.width: 1; border.color: c.linha }
        Overlay.modal: Rectangle { color: Qt.rgba(0.1, 0.06, 0.2, 0.35) }
        header: Text { text: cx.title; padding: 22; bottomPadding: 0; font.pixelSize: 18; font.weight: Font.Bold; color: c.texto }
    }
    Caixa {
        id: confirmarJuntar
        width: 540
        title: "Juntar estas partições?"
        contentItem: Text {
            wrapMode: Text.WordWrap; color: c.texto; lineHeight: 1.15
            text: "Vai ser criado o disco «" + campoNome.text.trim() + "» com:\n\n"
                  + janela.partesEscolhidas.map(p => "   •  " + (p.etiqueta || "Disco " + p.nome) + "  (" + p.nome + ", " + p.tamanho + ")").join("\n")
                  + "\n\nEm cada partição aparece a pasta «CarinaeOS-Juntos», e lá dentro uma pasta com o nome dela. "
                  + "O ficheiro dos discos do arranque (/etc/fstab) ganha as linhas para montar tudo sozinho (fica guardada uma cópia). "
                  + "Nada é formatado nem apagado."
        }
        footer: RowLayout {
            spacing: 10
            Item { Layout.fillWidth: true }
            Botao { texto: "Cancelar"; onClicado: confirmarJuntar.close() }
            Botao { texto: "Juntar"; destaque: true; onClicado: { confirmarJuntar.close(); juntar.criar(campoNome.text.trim(), janela.escolhidas) } }
            Item { width: 12; height: 64 }
        }
    }
    Caixa {
        id: confirmarDesfazer
        property string nome: ""
        width: 480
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
            Item { width: 12; height: 64 }
        }
    }
}
