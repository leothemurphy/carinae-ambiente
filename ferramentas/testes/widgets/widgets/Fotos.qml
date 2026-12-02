import QtQuick
import CarinaeOS.Base
// Fotos: as imagens de uma pasta (a "Imagens", ou outra), a trocar de 30 em 30 segundos.
// Um clique passa à seguinte; duplo clique abre a foto.
Item {
    id: fot
    property var w
    property var cartao
    readonly property string textoConfigurar: "Escolher a pasta…"
    function configurar() { cartao.editando = true; }
    readonly property string pasta: cartao.dados.pasta || ""
    property string pastaReal: ""
    property var lista: []
    property int atual: 0
    function procurar() {
        const p = pasta ? w.aspas(pasta) : "\"$(xdg-user-dir PICTURES 2>/dev/null || echo $HOME/Imagens)\"";
        Sistema.correr("d=" + p + "; echo \"$d\"; find \"$d\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) "
                       + "-not -path '*/.*' 2>/dev/null | head -800", function (s) {
            const l = (s || "").split("\n").filter(x => x);
            fot.pastaReal = l.shift() || "";
            // misturadas, para não ver sempre as mesmas primeiro
            for (let i = l.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [l[i], l[j]] = [l[j], l[i]]; }
            fot.lista = l; fot.atual = 0;
        });
    }
    onPastaChanged: procurar()
    Component.onCompleted: procurar()
    Timer { interval: 30000; running: fot.w.visible && fot.lista.length > 1; repeat: true; onTriggered: fot.seguinte() }
    Timer { interval: 600000; running: fot.w.visible; repeat: true; onTriggered: fot.procurar() }
    function seguinte() { if (lista.length) atual = (atual + 1) % lista.length; }
    readonly property string foto: lista.length ? "file://" + lista[atual] : ""
    // duas imagens que se cruzam suavemente: a nova carrega na que está escondida e depois troca
    property bool emA: true
    onFotoChanged: { if (emA) b.source = foto; else a.source = foto; emA = !emA; }
    Rectangle {
        anchors.fill: parent; anchors.margins: -8
        radius: 16; color: Qt.rgba(0, 0, 0, 0.18); clip: true
        Image { id: a; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(640, 640)
                opacity: fot.emA && status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 900 } } }
        Image { id: b; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(640, 640)
                opacity: !fot.emA && status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 900 } } }
        Texto {
            visible: fot.lista.length === 0 && !fot.cartao.editando
            anchors.centerIn: parent; width: parent.width - 30
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            text: "Não há fotos em\n" + (fot.pastaReal || "Imagens"); font.pixelSize: 13; opacity: 0.8
        }
        MouseArea {
            anchors.fill: parent
            enabled: !fot.cartao.editando
            onClicked: fot.seguinte()
            onDoubleClicked: if (fot.lista.length) Sistema.executar("xdg-open " + fot.w.aspas(fot.lista[fot.atual]))
        }
    }
    Rectangle {
        visible: fot.cartao.editando
        onVisibleChanged: if (visible) { campo.text = fot.pasta || fot.pastaReal; campo.focar(); campo.selectAll(); }
        anchors.fill: parent; anchors.margins: -8
        radius: 16; color: Qt.rgba(0.07, 0.06, 0.11, 0.85)
        Column {
            anchors.fill: parent; anchors.margins: 14
            spacing: 8
            Texto { text: "A pasta das fotos:"; font.pixelSize: 13 }
            Campo { id: campo; w: fot.w; width: parent.width; onAccepted: { fot.w.mudar(fot.cartao.dados.id, { pasta: text.trim() }); fot.cartao.editando = false; } }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: [{ t: "Imagens", c: "" }, { t: "Área de trabalho", c: Sistema.casa + "/Área de trabalho" },
                            { t: "Transferências", c: Sistema.casa + "/Transferências" }, { t: "Papéis de parede", c: Sistema.casa + "/.local/share/carinaeos/papeis" }]
                    delegate: Botao {
                        required property var modelData
                        texto: modelData.t
                        onClicado: { fot.w.mudar(fot.cartao.dados.id, { pasta: modelData.c }); fot.cartao.editando = false; }
                    }
                }
            }
        }
    }
}
