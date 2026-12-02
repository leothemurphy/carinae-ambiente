/*
    CarinaeOS — o menu do botão direito no papel de parede, arrumado: em cima os atalhos grandes (papel de
    parede, telas, terminal, configurações), depois o que é da área de trabalho (widgets, ícones, pastas,
    zonas), depois a área atual (com o nome dela) e, em baixo, recarregar o ambiente.
    As opções são as do menu antigo do Fundo.qml (lidas dele: o que lá estiver, aparece aqui, e cada uma faz
    o mesmo que fazia). Abre por cima das janelas; fecha ao escolher, ao clicar no papel de parede ou
    quando o rato sai dele.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Window
import CarinaeOS.Base
import CarinaeOS.Compat as C
import "file:///usr/local/share/carinaeos/comum/tema"

Window {
    id: mf
    property var fundo                  // a janela do papel de parede
    property var menu                   // o menu antigo (C.Menu) de onde vêm as opções

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    title: "CarinaeOS Menu do papel de parede"
    visible: false
    width: 384
    height: caixa.height + 28

    // ---- as opções, arrumadas em grupos --------------------------------------------------------------
    property var atalhos: []            // os 4 grandes, lá em cima
    property var mesa: []               // a área de trabalho (widgets, ícones, pastas, zonas…)
    property string tituloArea: ""
    property var area: []               // a área atual (renomear, personalizar, nova, apagar)
    property var fim: []                // recarregar o ambiente
    readonly property var grandes: [
        { re: /papel de parede…$/i, t: "Papel de parede", cor: ["#ff9a5a", "#e8523a"] },
        { re: /^telas/i, t: "Telas", cor: ["#5ab8ff", "#2f6fe0"] },
        { re: /terminal/i, t: "Terminal", cor: ["#5e6b7e", "#2c3442"] },
        { re: /^configura/i, t: "Configurações", cor: ["#a98bff", "#6a3df0"] }
    ]
    function ler() {
        const at = [], me = [], ar = [], fi = [];
        let tit = "", naArea = false;
        const l = menu ? menu.content : [];
        for (let i = 0; i < l.length; i++) {
            const o = l[i];
            if (!o || o.separator || o.visible === false) continue;
            if (o.section) { naArea = true; tit = String(o.text || ""); continue; }
            const t = String(o.text || "");
            if (/^recarregar/i.test(t)) { fi.push(o); continue; }
            if (naArea) { ar.push(o); continue; }
            let g = null;
            for (const x of grandes) if (x.re.test(t)) { g = x; break; }
            if (g && at.length < 4) at.push({ o: o, t: g.t, cor: g.cor });
            else me.push(o);
        }
        // a área de trabalho por ordem: widgets, ícones, pastas, e por fim as zonas das janelas
        const ordem = [/widget/i, /ícones/i, /pasta/i, /organizar/i];
        const peso = o => { const t = String(o.text || ""); for (let k = 0; k < ordem.length; k++) if (ordem[k].test(t)) return k; return ordem.length; };
        me.sort((a, b) => peso(a) - peso(b));
        atalhos = at; mesa = me; area = ar; fim = fi;
        tituloArea = tit.replace(/^Área:\s*/i, "");
    }
    function icone(o) { return typeof o.icon === "string" ? o.icon : (o.icon && o.icon.name ? o.icon.name : String(o.icon || "")); }
    function texto(o) { return String(o.text || ""); }
    function escolher(o) {
        if (o.enabled === false) return;
        fechar();
        o.clicked();
    }

    // ---- abrir e fechar --------------------------------------------------------------------------------
    property bool entrou: false
    function abrir(x, y) {
        ler();
        const s = fundo.screen;
        mf.screen = s;
        // onde se clicou, sem sair do ecrã (e para cima/esquerda se não couber)
        const gx = fundo.x + x, gy = fundo.y + y;
        const sx = s ? s.virtualX : 0, sy = s ? s.virtualY : 0, sw = s ? s.width : 1920, sh = s ? s.height : 1080;
        mf.x = gx + width > sx + sw - 4 ? Math.max(sx + 4, gx - width + 14) : gx - 14;
        mf.y = gy + height > sy + sh - 60 ? Math.max(sy + 36, gy - height + 14) : gy - 14;
        entrou = false;
        visible = true;
        caixa.opacity = 0; caixa.scale = 0.94;
        abrirAnim.restart();
        semRato.restart();
    }
    function fechar() { visible = false; sair.stop(); semRato.stop(); }
    NumberAnimation { id: abrirAnim; target: caixa; properties: "opacity,scale"; to: 1; duration: 150; easing.type: Easing.OutCubic }
    // o rato saiu do menu: fecha daqui a pouco (se voltar, fica)
    Timer { id: sair; interval: 650; onTriggered: mf.fechar() }
    // abriu e o rato nunca lá foi: fecha sozinho
    Timer { id: semRato; interval: 6000; onTriggered: if (!mf.entrou) mf.fechar() }

    // ---- o desenho ---------------------------------------------------------------------------------------
    readonly property color texto1: Tema.c("#ffffff")
    readonly property color texto2: Tema.c("#b9b2cc")
    readonly property color realce: Tema.rgba(0.49, 0.30, 1, 0.26)
    // sombra suave
    Rectangle { x: 10; y: 16; width: caixa.width + 4; height: caixa.height; radius: 22; color: Qt.rgba(0, 0, 0, 0.16); opacity: caixa.opacity }
    Rectangle {
        id: caixa
        x: 12; y: 10
        width: mf.width - 24
        height: col.implicitHeight + 20
        radius: 20
        color: Tema.rgba(0.11, 0.10, 0.17, 0.97)
        border.color: Tema.rgba(1, 1, 1, 0.13)
        transformOrigin: Item.TopLeft
        HoverHandler {
            onHoveredChanged: {
                if (hovered) { mf.entrou = true; sair.stop(); }
                else if (mf.entrou) sair.restart();
            }
        }
        Column {
            id: col
            x: 10; y: 10; width: parent.width - 20
            spacing: 2

            // os atalhos grandes
            Row {
                visible: mf.atalhos.length > 0
                width: parent.width
                Repeater {
                    model: mf.atalhos
                    delegate: Rectangle {
                        required property var modelData
                        width: col.width / Math.max(1, mf.atalhos.length); height: 86; radius: 14
                        color: rg.containsMouse ? mf.realce : "transparent"
                        Rectangle {
                            id: quad
                            anchors.horizontalCenter: parent.horizontalCenter; y: 8
                            width: 40; height: 40; radius: 12
                            gradient: Gradient { GradientStop { position: 0; color: modelData.cor[0] } GradientStop { position: 1; color: modelData.cor[1] } }
                            C.Icon { anchors.centerIn: parent; width: 22; height: 22; source: mf.icone(modelData.o); color: "white" }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: quad.bottom; anchors.topMargin: 6
                               width: parent.width - 4; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                               wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9
                               text: modelData.t; color: mf.texto1; font.pixelSize: 11 }
                        MouseArea { id: rg; anchors.fill: parent; hoverEnabled: true; onClicked: mf.escolher(modelData.o) }
                    }
                }
            }
            Separador { visible: mf.atalhos.length > 0 && mf.mesa.length > 0 }
            Titulo { visible: mf.mesa.length > 0; texto: "Área de trabalho" }
            Repeater { model: mf.mesa; delegate: Opcao { required property var modelData; o: modelData; onEscolhida: mf.escolher(modelData) } }
            Separador { visible: mf.area.length > 0 }
            // a área atual, com o nome
            Item {
                visible: mf.area.length > 0
                width: parent.width; height: 30
                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "ÁREA"; color: mf.texto2; font.pixelSize: 10; font.weight: Font.DemiBold; font.letterSpacing: 1 }
                Rectangle {
                    x: 50; anchors.verticalCenter: parent.verticalCenter
                    width: nomeArea.implicitWidth + 18; height: 22; radius: 11
                    color: Tema.rgba(0.49, 0.30, 1, 0.22); border.color: Tema.rgba(0.62, 0.52, 1, 0.5)
                    Text { id: nomeArea; anchors.centerIn: parent; text: mf.tituloArea; color: mf.texto1; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
            Repeater { model: mf.area; delegate: Opcao { required property var modelData; o: modelData; onEscolhida: mf.escolher(modelData) } }
            Separador { visible: mf.fim.length > 0 }
            Repeater { model: mf.fim; delegate: Opcao { required property var modelData; o: modelData; pequena: true; onEscolhida: mf.escolher(modelData) } }
        }
    }

    component Separador: Item {
        width: parent ? parent.width : 0; height: 9
        Rectangle { anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Tema.rgba(1, 1, 1, 0.09) }
    }
    component Titulo: Text {
        property string texto
        text: texto.toUpperCase()
        leftPadding: 10; topPadding: 2; bottomPadding: 4
        color: Tema.c("#b9b2cc"); font.pixelSize: 10; font.weight: Font.DemiBold; font.letterSpacing: 1
    }
    component Opcao: Rectangle {
        id: op
        property var o
        property bool pequena: false
        readonly property string t: o ? String(o.text || "") : ""
        readonly property bool perigo: /^apagar/i.test(t)
        readonly property bool ativo: o ? o.enabled !== false : false
        width: parent ? parent.width : 0; height: pequena ? 30 : 36; radius: 10
        color: ro.containsMouse && ativo ? (perigo ? Qt.rgba(1, 0.33, 0.33, 0.22) : Tema.rgba(0.49, 0.30, 1, 0.26)) : "transparent"
        opacity: ativo ? 1 : 0.4
        C.Icon {
            id: ic
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: op.pequena ? 15 : 18; height: width
            source: op.o ? (typeof op.o.icon === "string" ? op.o.icon : String(op.o.icon || "")) : ""
            color: op.perigo ? "#ff8a80" : Tema.c("#ffffff")
        }
        Text {
            anchors.left: ic.right; anchors.leftMargin: 12; anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: op.t.replace(/\s*\(as janelas passam para outra\)/, "").replace(/ desta área…$/, "…")
            elide: Text.ElideRight
            color: op.perigo ? "#ff9e94" : Tema.c(op.pequena ? "#b9b2cc" : "#ffffff")
            font.pixelSize: op.pequena ? 12 : 13
        }
        signal escolhida()
        MouseArea { id: ro; anchors.fill: parent; hoverEnabled: true; cursorShape: op.ativo ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (op.ativo) op.escolhida() }
    }
}
