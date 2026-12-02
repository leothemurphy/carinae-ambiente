/*
    CarinaeOS — os ícones da área de trabalho: o que está guardado na pasta "Área de trabalho" aparece no
    ecrã principal, por cima do papel de parede. Arrastar ficheiros para cá guarda-os aqui (no mesmo disco
    move, de outro disco/rede copia; nunca escreve por cima: "nome (2)"). Os ícones arrastam-se e ficam onde
    se largam. Um clique escolhe, duplo clique abre; botão direito: abrir, mostrar no Documentos, mudar o
    nome, copiar o caminho, mover para o lixo. No menu do papel de parede: mostrar/esconder, nova pasta,
    organizar. Posições e "mostrar" em ~/.config/carinaeos/mesa.json. Igual em X11 e Wayland.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Controls.Basic as QQC2
import Qt.labs.folderlistmodel
import CarinaeOS.Base
import CarinaeOS.Compat as C
import "areas.js" as Areas

Item {
    id: mesa

    property var fundo                       // a janela do papel de parede
    readonly property string ficheiroConf: Sistema.casa + "/.config/carinaeos/mesa.json"
    property var conf: ({})
    readonly property bool mostrar: conf.mostrar !== false
    property string pasta: ""                // a pasta "Área de trabalho" (xdg-user-dir DESKTOP)
    property string escolhido: ""            // o nome do ícone escolhido
    property string aMudarNome: ""
    property var largadoEm: ({})             // nome -> [x, y] do que se largou agora (para ficar onde caiu)

    // a grelha
    readonly property int celL: 104
    readonly property int celA: 112
    readonly property int margemX: 18
    readonly property int topo: 58           // por baixo da barra de cima
    readonly property int fundoLivre: 96     // por cima da Dock
    readonly property int linhas: Math.max(1, Math.floor((height - topo - fundoLivre) / celA))
    readonly property int colunas: Math.max(1, Math.floor((width - margemX * 2) / celL))

    function lerConf() {
        try { conf = JSON.parse(Sistema.lerTexto(ficheiroConf) || "{}") || {}; } catch (e) { conf = {}; }
    }
    function gravarConf(c) {
        conf = c;
        Sistema.gravarTexto(ficheiroConf, JSON.stringify(c, null, 1));
    }
    function alternar() {
        const c = Object.assign({}, conf);
        c.mostrar = !mostrar;
        gravarConf(c);
    }
    function organizar() {
        const c = Object.assign({}, conf);
        c.pos = {};
        gravarConf(c);
    }
    function caminho(nome) { return pasta + "/" + nome; }
    function q(t) { return Areas.aspas(t); }

    // ---- onde fica cada ícone: o lugar guardado, ou o primeiro livre (em colunas, de cima para baixo)
    property var lugares: ({})
    function arrumar() {
        const pos = (conf.pos || {});
        const ocupado = {};
        const r = {};
        const nomes = [];
        for (let i = 0; i < ficheiros.count; i++) nomes.push(ficheiros.get(i, "fileName"));
        const celula = (c, l) => c + "," + l;
        for (const n of nomes) {
            const p = pos[n];
            if (p && p[0] < colunas && p[1] < linhas && !ocupado[celula(p[0], p[1])]) {
                r[n] = p; ocupado[celula(p[0], p[1])] = true;
            }
        }
        let c = 0, l = 0;
        for (const n of nomes) {
            if (r[n]) continue;
            while (ocupado[celula(c, l)] && c < colunas) { l++; if (l >= linhas) { l = 0; c++; } }
            r[n] = [Math.min(c, colunas - 1), l];
            ocupado[celula(c, l)] = true;
        }
        lugares = r;
    }
    function guardarLugar(nome, c, l) {
        const p = Object.assign({}, conf.pos || {});
        // se já lá estava outro, troca com ele
        for (const k in lugares) {
            if (k !== nome && lugares[k][0] === c && lugares[k][1] === l) p[k] = lugares[nome];
        }
        p[nome] = [c, l];
        const cf = Object.assign({}, conf);
        cf.pos = p;
        gravarConf(cf);
        arrumar();
    }
    function celulaEm(x, y) {
        return [Math.max(0, Math.min(colunas - 1, Math.round((x - margemX) / celL))),
                Math.max(0, Math.min(linhas - 1, Math.round((y - topo) / celA)))];
    }

    // ---- ações
    function abrir(nome) {
        const p = caminho(nome);
        if (nome.endsWith(".desktop")) Sistema.executar("gio launch " + q(p));
        else Sistema.executar("xdg-open " + q(p));
    }
    function mostrarNoDocumentos(nome) {
        Sistema.executar("carinaeos-arquivos " + q(caminho(nome)) + " || xdg-open " + q(pasta));
    }
    function paraOLixo(nome) {
        Sistema.correr("gio trash " + q(caminho(nome)), function () {});
        if (escolhido === nome) escolhido = "";
    }
    function copiarCaminho(nome) {
        Sistema.correr("p=" + q(caminho(nome)) + "; if [ -n \"$WAYLAND_DISPLAY\" ] && command -v wl-copy >/dev/null; "
                       + "then printf %s \"$p\" | wl-copy; else printf %s \"$p\" | xclip -selection clipboard; fi", function () {});
    }
    function comecarNome(nome) {
        aMudarNome = nome;
        Sistema.focarTeclado(fundo);
    }
    function mudarNome(antigo, novo) {
        aMudarNome = "";
        novo = novo.replace(/\//g, "-").trim();
        if (!novo || novo === antigo) return;
        Sistema.correr("[ -e " + q(caminho(novo)) + " ] || mv -n " + q(caminho(antigo)) + " " + q(caminho(novo)), function () {
            const p = Object.assign({}, mesa.conf.pos || {});
            if (p[antigo]) { p[novo] = p[antigo]; delete p[antigo]; }
            const cf = Object.assign({}, mesa.conf); cf.pos = p; mesa.gravarConf(cf);
        });
    }
    function novaPasta(x, y) {
        const base = "Nova pasta";
        Sistema.correr("d=" + q(pasta) + "; n=" + q(base) + "; i=2; while [ -e \"$d/$n\" ]; do n=" + q(base) + "\" $i\"; i=$((i+1)); done; "
                       + "mkdir -p \"$d/$n\" && printf %s \"$n\"", function (nome) {
            nome = (nome || "").trim();
            if (!nome) return;
            if (x !== undefined && x !== null) { const lg = Object.assign({}, mesa.largadoEm); lg[nome] = mesa.celulaEm(x, y); mesa.largadoEm = lg; }
            mesa.escolhido = nome;
            mesa.comecarNome(nome);
        });
    }
    // largar ficheiros vindos de fora: no mesmo disco move, noutro copia; nunca por cima de outro
    function receber(urls, x, y) {
        const caminhos = [];
        for (const u of urls) {
            const s = String(u);
            if (!s.startsWith("file://")) continue;
            const p = decodeURIComponent(s.substring(7));
            if (p.substring(0, p.lastIndexOf("/")) === pasta) continue;      // já está cá
            caminhos.push(p);
        }
        if (!caminhos.length) return;
        const cel = celulaEm(x, y);
        let script = "d=" + q(pasta) + "; for f in";
        for (const p of caminhos) script += " " + q(p);
        script += "; do b=$(basename \"$f\"); a=\"$d/$b\"; i=2; while [ -e \"$a\" ]; do "
                + "case \"$b\" in *.*) a=\"$d/${b%.*} ($i).${b##*.}\";; *) a=\"$d/$b ($i)\";; esac; i=$((i+1)); done; "
                + "if [ \"$(stat -c %d \"$f\" 2>/dev/null)\" = \"$(stat -c %d \"$d\")\" ]; then mv -n \"$f\" \"$a\"; else cp -rn \"$f\" \"$a\"; fi; "
                + "basename \"$a\"; done";
        Sistema.correr(script, function (saida) {
            const lg = Object.assign({}, mesa.largadoEm);
            let c = cel[0], l = cel[1];
            for (const n of (saida || "").split("\n")) {
                if (!n) continue;
                lg[n] = [c, l];
                l++; if (l >= mesa.linhas) { l = 0; c++; }
            }
            mesa.largadoEm = lg;
        });
    }

    function iconePara(nome, ePasta) {
        if (ePasta) return "folder";
        const e = nome.toLowerCase().split(".").pop();
        const mapa = {
            pdf: "application-pdf", jpg: "image-jpeg", jpeg: "image-jpeg", png: "image-png", gif: "image-gif",
            webp: "image-x-generic", svg: "image-svg+xml", mp3: "audio-x-generic", ogg: "audio-x-generic",
            flac: "audio-x-generic", wav: "audio-x-generic", mp4: "video-x-generic", mkv: "video-x-generic",
            webm: "video-x-generic", avi: "video-x-generic", zip: "application-zip", gz: "application-x-compressed-tar",
            xz: "application-x-compressed-tar", "7z": "application-x-7z-compressed", rar: "application-x-rar",
            deb: "application-x-deb", iso: "application-x-cd-image", txt: "text-plain", md: "text-x-generic",
            odt: "x-office-document", doc: "x-office-document", docx: "x-office-document", ods: "x-office-spreadsheet",
            xls: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", csv: "x-office-spreadsheet",
            odp: "x-office-presentation", ppt: "x-office-presentation", pptx: "x-office-presentation",
            html: "text-html", sh: "text-x-script", py: "text-x-python", appimage: "application-x-executable",
            exe: "application-x-ms-dos-executable", "3mf": "application-x-object", stl: "application-x-object"
        };
        return mapa[e] || "text-x-generic";
    }
    function eImagem(nome) { return /\.(png|jpe?g|webp|gif|bmp)$/i.test(nome); }
    // um atalho .desktop: o nome e o ícone de dentro
    function atalho(p) {
        if (!String(p).endsWith(".desktop")) return { nome: "", icone: "application-x-executable" };
        const t = Sistema.lerTexto(p) || "";
        const nome = (t.match(/^Name\[pt_PT\]=(.*)$/m) || t.match(/^Name\[pt\]=(.*)$/m) || t.match(/^Name=(.*)$/m) || [])[1] || "";
        const ic = (t.match(/^Icon=(.*)$/m) || [])[1] || "application-x-executable";
        return { nome: nome, icone: ic };
    }

    Component.onCompleted: {
        lerConf();
        Sistema.correr("d=$(xdg-user-dir DESKTOP 2>/dev/null); [ -n \"$d\" ] && [ \"$d\" != \"$HOME\" ] || d=\"$HOME/Área de trabalho\"; "
                       + "mkdir -p \"$d\"; printf %s \"$d\"", function (s) { mesa.pasta = (s || "").trim(); });
    }

    FolderListModel {
        id: ficheiros
        folder: mesa.pasta ? "file://" + mesa.pasta : ""
        showDirsFirst: true
        showHidden: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name
        onCountChanged: Qt.callLater(mesa.arrumar)
        onStatusChanged: if (status === FolderListModel.Ready) Qt.callLater(mesa.arrumar)
    }
    onConfChanged: Qt.callLater(arrumar)
    onLinhasChanged: Qt.callLater(arrumar)
    onColunasChanged: Qt.callLater(arrumar)
    // o que acabou de chegar fica onde se largou
    onLargadoEmChanged: Qt.callLater(function () {
        const p = Object.assign({}, conf.pos || {});
        let mudou = false;
        for (const n in largadoEm) { p[n] = largadoEm[n]; mudou = true; }
        if (!mudou) return;
        const cf = Object.assign({}, conf); cf.pos = p;
        largadoEm = {};
        gravarConf(cf);
    })

    // largar coisas vindas de fora (Documentos, navegador, outra pasta…)
    DropArea {
        anchors.fill: parent
        enabled: mesa.mostrar && mesa.pasta !== ""
        keys: ["text/uri-list"]
        onDropped: (ev) => {
            if (!ev.hasUrls) return;
            mesa.receber(ev.urls, ev.x, ev.y);
            ev.acceptProposedAction();
        }
    }

    Repeater {
        model: mesa.mostrar ? ficheiros : null
        delegate: Item {
            id: icone
            required property string fileName
            required property string filePath
            required property bool fileIsDir
            readonly property var lugar: mesa.lugares[fileName] || [0, 0]
            readonly property bool escolhido: mesa.escolhido === fileName
            readonly property bool eAtalho: fileName.endsWith(".desktop")
            readonly property var infoAtalho: eAtalho ? mesa.atalho(filePath) : null
            width: mesa.celL - 6
            height: mesa.celA - 6
            x: mesa.margemX + lugar[0] * mesa.celL
            y: mesa.topo + lugar[1] * mesa.celA
            z: arrasto.active ? 10 : 1
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            // o que se arrasta é o "corpo"; ao largar volta a 0 e o ícone vai para a célula nova
            Item {
            id: corpo
            width: parent.width; height: parent.height

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: icone.escolhido ? Qt.rgba(0.49, 0.30, 1, 0.38) : (rato.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent")
                border.width: icone.escolhido || rato.containsMouse ? 1 : 0
                border.color: icone.escolhido ? Qt.rgba(0.78, 0.68, 1, 0.9) : Qt.rgba(1, 1, 1, 0.3)
            }
            // imagens: uma miniatura; o resto: o ícone do tipo
            Image {
                id: mini
                visible: mesa.eImagem(icone.fileName) && status === Image.Ready
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8; width: 60; height: 60
                source: mesa.eImagem(icone.fileName) ? "file://" + icone.filePath : ""
                sourceSize: Qt.size(120, 120)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            C.Icon {
                visible: !mini.visible
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6; width: 64; height: 64
                source: icone.eAtalho && icone.infoAtalho ? icone.infoAtalho.icone : mesa.iconePara(icone.fileName, icone.fileIsDir)
                fallback: icone.fileIsDir ? "folder" : "text-x-generic"
            }
            Text {
                visible: mesa.aMudarNome !== icone.fileName
                y: 74
                width: parent.width - 6; anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: icone.escolhido ? 4 : 2
                elide: Text.ElideRight
                text: icone.eAtalho && icone.infoAtalho && icone.infoAtalho.nome ? icone.infoAtalho.nome : icone.fileName
                color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold
                style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.6)
                textFormat: Text.PlainText
            }
            QQC2.TextField {
                id: campoNome
                visible: mesa.aMudarNome === icone.fileName
                y: 74; width: parent.width + 30; anchors.horizontalCenter: parent.horizontalCenter
                height: 26; padding: 4
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
                background: Rectangle { radius: 6; color: "white"; border.color: "#7c4dff"; border.width: 2 }
                function comecar() {
                    text = icone.fileName;
                    forceActiveFocus();
                    const p = text.lastIndexOf(".");
                    select(0, p > 0 && !icone.fileIsDir ? p : text.length);
                }
                onVisibleChanged: if (visible) comecar()
                Component.onCompleted: if (visible) comecar()
                onAccepted: mesa.mudarNome(icone.fileName, text)
                Keys.onEscapePressed: mesa.aMudarNome = ""
                onActiveFocusChanged: if (!activeFocus && visible) mesa.mudarNome(icone.fileName, text)
            }

            }
            DragHandler {
                id: arrasto
                target: corpo
                onActiveChanged: if (!active) {
                    const c = mesa.celulaEm(icone.x + corpo.x, icone.y + corpo.y);
                    corpo.x = 0; corpo.y = 0;
                    mesa.guardarLugar(icone.fileName, c[0], c[1]);
                }
            }
            MouseArea {
                id: rato
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (ev) => {
                    mesa.escolhido = icone.fileName;
                    if (ev.button === Qt.RightButton) {
                        menuIcone.nome = icone.fileName;
                        menuIcone.pasta = icone.fileIsDir;
                        const p = rato.mapToItem(mesa.fundo.contentItem, ev.x, ev.y);
                        menuIcone.open(p.x, p.y);
                    }
                }
                onDoubleClicked: (ev) => { if (ev.button === Qt.LeftButton) mesa.abrir(icone.fileName); }
            }
        }
    }

    C.Menu {
        id: menuIcone
        property string nome: ""
        property bool pasta: false
        visualParent: mesa.fundo ? mesa.fundo.contentItem : null
        C.MenuItem { text: "Abrir"; icon: "document-open"; onClicked: mesa.abrir(menuIcone.nome) }
        C.MenuItem { text: "Mostrar no Documentos"; icon: "carinaeos-arquivos"; onClicked: mesa.mostrarNoDocumentos(menuIcone.nome) }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Mudar o nome…"; icon: "edit-rename"; onClicked: mesa.comecarNome(menuIcone.nome) }
        C.MenuItem { text: "Copiar o caminho"; icon: "edit-copy"; onClicked: mesa.copiarCaminho(menuIcone.nome) }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Mover para o lixo"; icon: "user-trash"; onClicked: mesa.paraOLixo(menuIcone.nome) }
    }
}
