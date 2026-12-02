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
    // cada ecrã tem os seus ícones; o que não tem ecrã guardado (ou é de um ecrã desligado) vai para o principal
    readonly property string ecra: fundo && fundo.ecra ? fundo.ecra.name : ""
    readonly property bool principal: fundo ? fundo.principal : true
    readonly property bool wayland: Qt.platform.pluginName.indexOf("wayland") >= 0
    // a Gravidade-wl nova já não deixa o desenho do arrastar "apanhar" o largar: aí o desenho vai com o rato
    readonly property bool semDesenho: wayland && (Sistema.lerTexto("/usr/local/share/carinaeos-wl/arrastar-com-desenho") || "").trim() !== "sim"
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

    property string confTexto: ""
    function lerConf() {
        const t = Sistema.lerTexto(ficheiroConf) || "{}";
        if (t === confTexto) return;
        confTexto = t;
        try { conf = JSON.parse(t) || {}; } catch (e) { conf = {}; }
    }
    function gravarConf(c) {
        conf = c;
        confTexto = JSON.stringify(c, null, 1);
        Sistema.gravarTexto(ficheiroConf, confTexto);
    }
    // os outros ecrãs também mudam o mesa.json: relê-se de vez em quando (só lê um ficheiro pequeno)
    Timer { interval: 2000; running: true; repeat: true; onTriggered: mesa.lerConf() }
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
    // registo pequeno do arrastar/largar, para se ver o que aconteceu (~/.cache/carinaeos/mesa.log)
    function registar(t) {
        Sistema.correr("mkdir -p \"$HOME/.cache/carinaeos\"; printf '%s %s\\n' \"$(date +%T)\" " + q(ecra + ": " + t)
                       + " >> \"$HOME/.cache/carinaeos/mesa.log\"", function () {});
    }
    function q(t) { return Areas.aspas(t); }

    // ---- onde fica cada ícone: no sítio exato onde foi largado (píxeis) ou, se ainda não tem sítio,
    //      no primeiro lugar livre da grelha (em colunas, de cima para baixo)
    readonly property int meioX: (celL - 6) / 2      // o ponto do ícone que fica debaixo do ponteiro
    readonly property int meioY: 36
    property var lugares: ({})
    function emPixeis(p) {
        return p[3] === "p" ? [p[0], p[1]] : [margemX + p[0] * celL, topo + p[1] * celA];   // antes era célula
    }
    function arrumar() {
        const pos = (conf.pos || {});
        const ocupado = {};
        const r = {};
        const nomes = [];
        for (let i = 0; i < ficheiros.count; i++) nomes.push(ficheiros.get(i, "fileName"));
        const celula = (c, l) => c + "," + l;
        const ecras = [];
        for (const e of Qt.application.screens) ecras.push(e.name);
        const meu = (n) => {
            const dono = pos[n] && pos[n][2];
            return dono ? (dono === ecra || (ecras.indexOf(dono) < 0 && principal)) : principal;
        };
        for (const n of nomes) {
            const p = pos[n];
            if (!p || !meu(n)) continue;
            const q = emPixeis(p);
            q[0] = Math.max(0, Math.min(width - celL, q[0]));
            q[1] = Math.max(topo - 20, Math.min(height - celA - 20, q[1]));
            r[n] = q;
            ocupado[celula(Math.round((q[0] - margemX) / celL), Math.round((q[1] - topo) / celA))] = true;
        }
        let c = 0, l = 0;
        for (const n of nomes) {
            if (r[n] || !meu(n)) continue;
            while (ocupado[celula(c, l)] && c < colunas) { l++; if (l >= linhas) { l = 0; c++; } }
            r[n] = [margemX + Math.min(c, colunas - 1) * celL, topo + l * celA];
            ocupado[celula(c, l)] = true;
        }
        lugares = r;
    }
    // o sítio de um ícone largado com o ponteiro em (x, y): o ícone fica debaixo do ponteiro
    function lugarEm(x, y, i) {
        return [Math.round(x - meioX), Math.round(y - meioY + (i || 0) * celA), ecra, "p"];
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
            if (x !== undefined && x !== null) { const lg = Object.assign({}, mesa.largadoEm); lg[nome] = mesa.lugarEm(x, y); mesa.largadoEm = lg; }
            mesa.escolhido = nome;
            mesa.comecarNome(nome);
        });
    }
    // largar ficheiros vindos de fora: no mesmo disco move, noutro copia; nunca por cima de outro
    function receber(urls, x, y, destino) {
        registar("largado em " + Math.round(x) + "," + Math.round(y) + (destino ? " (pasta " + destino + ")" : "") + ": " + urls.length + " item(s)");
        const dentro = destino && destino !== pasta;          // largado em cima de uma pasta da mesa
        const alvo = dentro ? destino : pasta;
        const caminhos = [], daqui = [];
        for (const u of urls) {
            const s = String(u);
            if (!s.startsWith("file://")) continue;
            const p = decodeURIComponent(s.substring(7)).replace(/\/$/, "");
            if (p === alvo || alvo.startsWith(p + "/")) continue;              // uma pasta para dentro dela mesma
            if (!dentro && p.substring(0, p.lastIndexOf("/")) === pasta) { daqui.push(p.substring(p.lastIndexOf("/") + 1)); continue; }
            caminhos.push(p);
        }
        // os ícones da própria mesa (deste ou de outro ecrã): só mudam de lugar
        if (daqui.length) {
            const p = Object.assign({}, conf.pos || {});
            daqui.forEach((n, i) => { p[n] = lugarEm(x, y, i); });
            const cf = Object.assign({}, conf); cf.pos = p; gravarConf(cf);
        }
        if (!caminhos.length) return;
        let script = "d=" + q(alvo) + "; for f in";
        for (const p of caminhos) script += " " + q(p);
        script += "; do b=$(basename \"$f\"); a=\"$d/$b\"; i=2; while [ -e \"$a\" ]; do "
                + "case \"$b\" in *.*) a=\"$d/${b%.*} ($i).${b##*.}\";; *) a=\"$d/$b ($i)\";; esac; i=$((i+1)); done; "
                + "if [ \"$(stat -c %d \"$f\" 2>/dev/null)\" = \"$(stat -c %d \"$d\")\" ]; then mv -n \"$f\" \"$a\"; else cp -rn \"$f\" \"$a\"; fi; "
                + "basename \"$a\"; done";
        Sistema.correr(script, function (saida) {
            if (dentro) return;
            const lg = Object.assign({}, mesa.largadoEm);
            let i = 0;
            for (const n of (saida || "").split("\n")) {
                if (!n) continue;
                lg[n] = mesa.lugarEm(x, y, i++);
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
        onEntered: (ev) => mesa.seguir(ev.source, ev.x, ev.y)
        onPositionChanged: (ev) => mesa.seguir(ev.source, ev.x, ev.y)
        onExited: mesa.fonte = null
        onDropped: (ev) => {
            mesa.fonte = null;
            if (!ev.hasUrls) return;
            mesa.receber(ev.urls, ev.x, ev.y, "");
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
            readonly property var lugar: mesa.lugares[fileName] || [mesa.margemX, mesa.topo]
            visible: mesa.lugares[fileName] !== undefined
            property var imagem: null           // o desenho do ícone, para ir com o rato ao arrastar
            readonly property bool escolhido: mesa.escolhido === fileName
            readonly property bool eAtalho: fileName.endsWith(".desktop")
            readonly property var infoAtalho: eAtalho ? mesa.atalho(filePath) : null
            width: mesa.celL - 6
            height: mesa.celA - 6
            x: lugar[0]
            y: lugar[1]
            z: 1
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Item {
            id: corpo
            width: parent.width; height: parent.height
            opacity: arrasto.active ? 0.45 : 1
            Drag.active: arrasto.active
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.MoveAction | Qt.CopyAction
            Drag.proposedAction: Qt.MoveAction
            Drag.mimeData: ({ "text/uri-list": "file://" + encodeURI(icone.filePath) + "\r\n",
                              "text/plain": icone.filePath })
            // no Wayland, com a Gravidade-wl antiga, o desenho ficava por baixo do rato e "apanhava" o largar:
            // aí vai só o cursor (ver semDesenho)
            Drag.imageSource: ""                 // o desenho que segue o rato é o "fantasma" da mesa (em baixo)
            // o que o fantasma precisa de saber (o fantasma pode estar noutro ecrã)
            readonly property string fNome: icone.eAtalho && icone.infoAtalho && icone.infoAtalho.nome ? icone.infoAtalho.nome : icone.fileName
            readonly property string fCaminho: icone.filePath
            readonly property string fIcone: icone.eAtalho && icone.infoAtalho ? icone.infoAtalho.icone : mesa.iconePara(icone.fileName, icone.fileIsDir)
            readonly property bool fImagem: mesa.eImagem(icone.fileName)
            Drag.onDragFinished: (acao) => mesa.registar("arrastar " + icone.fileName + " acabou: " +
                (acao === Qt.MoveAction ? "movido" : acao === Qt.CopyAction ? "copiado" : "ninguém aceitou"))
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: 36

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
                cache: true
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
                target: null                     // não se mexe nada aqui: quem leva o desenho é o sistema
            }
            // largar em cima de uma pasta da mesa: vai para dentro dela
            DropArea {
                anchors.fill: parent
                enabled: icone.fileIsDir
                keys: ["text/uri-list"]
                onEntered: (ev) => { const p = mapToItem(mesa, ev.x, ev.y); mesa.seguir(ev.source, p.x, p.y); }
                onPositionChanged: (ev) => { const p = mapToItem(mesa, ev.x, ev.y); mesa.seguir(ev.source, p.x, p.y); }
                onDropped: (ev) => {
                    mesa.fonte = null;
                    if (!ev.hasUrls) return;
                    mesa.receber(ev.urls, 0, 0, icone.filePath);
                    ev.acceptProposedAction();
                }
                Rectangle { anchors.fill: parent; radius: 12; visible: parent.containsDrag; color: Qt.rgba(0.49, 0.30, 1, 0.30); border.color: "white" }
            }
            MouseArea {
                id: rato
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                // o desenho para o arrastar prepara-se quando o rato passa por cima (já está pronto ao arrastar)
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

    // ---- o fantasma: o ícone que se está a arrastar, colado ao ponteiro
    property var fonte: null
    property real fx: 0
    property real fy: 0
    function seguir(src, x, y) {
        fonte = src && src.fCaminho !== undefined ? src : null;
        fx = x; fy = y;
    }
    Item {
        id: fantasma
        visible: mesa.fonte !== null
        z: 100
        x: mesa.fx - mesa.meioX
        y: mesa.fy - mesa.meioY
        width: mesa.celL - 6; height: mesa.celA - 6
        opacity: 0.9
        Rectangle { anchors.fill: parent; radius: 12; color: Qt.rgba(0.49, 0.30, 1, 0.30); border.color: Qt.rgba(1, 1, 1, 0.6) }
        Image {
            id: fMini
            visible: mesa.fonte !== null && mesa.fonte.fImagem && status === Image.Ready
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8; width: 60; height: 60
            source: mesa.fonte !== null && mesa.fonte.fImagem ? "file://" + mesa.fonte.fCaminho : ""
            sourceSize: Qt.size(120, 120)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        C.Icon {
            visible: !fMini.visible
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6; width: 64; height: 64
            source: mesa.fonte !== null ? mesa.fonte.fIcone : ""
            fallback: "text-x-generic"
        }
        Text {
            y: 74; width: parent.width - 6; anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            text: mesa.fonte !== null ? mesa.fonte.fNome : ""
            color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold
            style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.6); textFormat: Text.PlainText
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
