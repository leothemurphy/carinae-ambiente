// CarinaeOS — Documentos, aspeto Carinae (de teste): a janela. Tem um painel (um Documentos inteiro,
// Painel.qml) ou, com o botão dos dois painéis (F6), dois painéis iguais lado a lado: como dois Documentos
// abertos na mesma janela, cada um com a sua barra lateral, abas, caminho, menus e atalhos. O painel onde se
// clicou por último tem a borda violeta e é o dos atalhos. Ao meio: «Copiar →» e «← Copiar».
// (Feito a partir de ferramentas/documentos-novo/janela.qml pelo fazer-carinae.py.)
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import "file:///usr/local/share/carinaeos/comum/tema"

ApplicationWindow {
    id: win
    readonly property string modoEscolher: arquivos.escolher.modo || ""
    width: modoEscolher ? 1040 : 1220; height: modoEscolher ? 680 : 780
    minimumWidth: 720; minimumHeight: 460
    visible: true
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    font.family: "Inter"
    font.pixelSize: 13

    readonly property bool maximizada: visibility === Window.Maximized || visibility === Window.FullScreen
    readonly property bool escuro: arquivos.escuro
    property bool duplo: false
    property var b: null                       // o motor do segundo painel (criado só quando se liga)
    property string lado: "A"                  // o painel ativo
    property int larguraAntes: 0
    readonly property var arqAtivo: lado === "B" && b ? b : arquivos
    title: modoEscolher ? (arquivos.escolher.titulo || (modoEscolher === "abrir" ? "Abrir" : "Salvar")) : arqAtivo.titulo
    onActiveChanged: if (active) { arquivos.verificarPasta(); if (duplo && b) b.verificarPasta() }

    function ligarDuplo(on) {
        if (on === duplo) return;
        if (on && !b) b = paineis.criar(arquivos.pagina === "" ? arquivos.caminho : arquivos.casa);
        if (on && !painelB.item) painelB.setSource("Painel.qml", { arq: b, win: win, objectName: "painelB" });
        if (on && !maximizada && width < 1500) {
            larguraAntes = width;
            const w = Math.min(Screen.desktopAvailableWidth - 40, 1640);
            x = Math.max(0, x - (w - width) / 2);
            width = w;
        }
        if (!on && larguraAntes && !maximizada) { width = larguraAntes; larguraAntes = 0; }
        duplo = on;
        lado = on ? "B" : "A";
        console.log("[documentos] dois painéis:", on);
    }

    // o claro/escuro é o mesmo nos dois painéis
    Connections {
        target: arquivos
        function onTemaMudou() { if (win.b && win.b.escuro !== arquivos.escuro) win.b.alternarTema() }
    }
    Connections {
        target: win.b
        ignoreUnknownSignals: true
        function onTemaMudou() { if (win.b.escuro !== arquivos.escuro) arquivos.alternarTema() }
    }

    // o fundo por trás dos dois cartões
    Rectangle {
        anchors.fill: parent
        visible: win.duplo
        radius: win.maximizada ? 0 : 12
        color: win.escuro ? Tema.c("#121214") : Tema.c("#dcdce2")
        border.width: win.maximizada ? 0 : 1
        border.color: win.escuro ? Tema.c("#3a3a3e") : Tema.rgba(0, 0, 0, 0.18)
        MouseArea {
            anchors.fill: parent
            onPressed: win.startSystemMove()
            onDoubleClicked: win.maximizada ? win.showNormal() : win.showMaximized()
        }
    }

    Loader {
        id: painelA
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        anchors.margins: win.duplo ? 6 : 0
        width: win.duplo ? (parent.width - meio.width) / 2 - 6 : parent.width
        Component.onCompleted: setSource("Painel.qml", { arq: arquivos, win: win, objectName: "painelA" })
    }
    Binding { target: painelA.item; property: "duplo"; value: win.duplo; when: painelA.status === Loader.Ready }
    Binding { target: painelA.item; property: "ativo"; value: !win.duplo || win.lado === "A"; when: painelA.status === Loader.Ready }
    Binding { target: painelA.item; property: "mostrarBotoes"; value: !win.duplo; when: painelA.status === Loader.Ready }
    Binding { target: painelA.item; property: "semBorda"; value: win.duplo ? Qt.RightEdge : 0; when: painelA.status === Loader.Ready }
    Binding { target: painelA.item; property: "outro"; value: win.b; when: painelA.status === Loader.Ready }
    Connections {
        target: painelA.item
        ignoreUnknownSignals: true
        function onPedirDuplo() { win.ligarDuplo(!win.duplo) }
        function onAtivado() { win.lado = "A" }
        function onAbrirNoOutro(c) { win.ligarDuplo(true); win.b.entrar(c) }
    }

    // ao meio: copiar o que está escolhido de um lado para o outro
    Item {
        id: meio
        visible: win.duplo
        anchors.left: painelA.right; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: win.duplo ? 52 : 0
        Column {
            anchors.centerIn: parent
            spacing: 12
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Copiar"; font.pixelSize: 11
                   color: win.escuro ? "#98989d" : "#6e6e73" }
            Repeater {
                model: [{ seta: "→", de: "A", dica: "Copiar o que está escolhido à esquerda para a pasta da direita" },
                        { seta: "←", de: "B", dica: "Copiar o que está escolhido à direita para a pasta da esquerda" }]
                delegate: Rectangle {
                    required property var modelData
                    readonly property var origem: modelData.de === "A" ? arquivos : win.b
                    readonly property var destino: modelData.de === "A" ? win.b : arquivos
                    readonly property bool pode: !!origem && !!destino && origem.selecao.length > 0 && destino.pagina === ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 38; height: 38; radius: 19
                    color: pode ? (rSeta.pressed ? Qt.darker(Tema.c("#6d4ae0"), 1.2) : Tema.c("#6d4ae0")) : (win.escuro ? "#3a3a3e" : "#c7c7cf")
                    Text { anchors.centerIn: parent; text: parent.modelData.seta; color: "white"; font.pixelSize: 19; font.weight: Font.Bold }
                    MouseArea { id: rSeta; anchors.fill: parent; hoverEnabled: true; enabled: parent.pode
                                onClicked: parent.origem.enviarSelecaoPara(parent.destino.caminho, false) }
                    ToolTip { visible: rSeta.containsMouse; text: parent.modelData.dica; delay: 400 }
                }
            }
        }
    }

    Loader {
        id: painelB
        visible: win.duplo
        anchors.left: meio.right; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
        anchors.margins: 6; anchors.leftMargin: 0
    }
    Binding { target: painelB.item; property: "duplo"; value: true; when: painelB.status === Loader.Ready }
    Binding { target: painelB.item; property: "ativo"; value: win.duplo && win.lado === "B"; when: painelB.status === Loader.Ready }
    Binding { target: painelB.item; property: "mostrarBotoes"; value: true; when: painelB.status === Loader.Ready }
    Binding { target: painelB.item; property: "semBorda"; value: Qt.LeftEdge; when: painelB.status === Loader.Ready }
    Binding { target: painelB.item; property: "outro"; value: arquivos; when: painelB.status === Loader.Ready }
    Connections {
        target: painelB.item
        ignoreUnknownSignals: true
        function onPedirDuplo() { win.ligarDuplo(false) }
        function onAtivado() { win.lado = "B" }
        function onAbrirNoOutro(c) { arquivos.entrar(c) }
    }
}
