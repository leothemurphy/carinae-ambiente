/*
    CarinaeOS — widgets na área de trabalho, por trás das janelas (como no Android): Relógio e tempo,
    A tocar agora, Estado do PC e Notas rápidas. Botão direito no papel de parede → "Adicionar widget…".
    Arrastam-se para onde se quiser (cada ecrã tem os seus); botão direito num widget: remover (e, no do
    tempo, mudar a cidade). Guardado em ~/.config/carinaeos/widgets.json (as notas em
    ~/.config/carinaeos/widgets/notas-ID.txt). Igual em X11 e Wayland. Só trabalham enquanto existem:
    sem widgets não corre nada.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Controls.Basic as QQC2
import CarinaeOS.Base
import CarinaeOS.Compat as C

Item {
    id: widgets

    property var fundo                       // a janela do papel de parede
    property Item papel: null                // a imagem do papel de parede (para o vidro líquido)
    // aparência: "escuro" (vidro escuro, leve) ou "liquido" (vidro líquido, como no macOS Tahoe)
    readonly property bool liquido: conf.aparencia === "liquido" && papel !== null
    function mudarAparencia(a) { const c = copia(); c.aparencia = a; gravar(c); }
    readonly property string ecra: fundo && fundo.ecra ? fundo.ecra.name : ""
    readonly property bool principal: fundo ? fundo.principal : true
    readonly property string ficheiroConf: Sistema.casa + "/.config/carinaeos/widgets.json"
    readonly property string pastaNotas: Sistema.casa + "/.config/carinaeos/widgets"
    property var conf: ({ lista: [] })
    property string confTexto: ""
    property point ultimoClique: Qt.point(width - 380, 90)

    readonly property var tipos: [
        { tipo: "relogio", nome: "Relógio e tempo", texto: "As horas, a data e o tempo lá fora", icone: "preferences-system-time", l: 330, a: 134 },
        { tipo: "musica", nome: "A tocar agora", texto: "O que está a tocar, com a capa e os botões", icone: "multimedia-player", l: 350, a: 132 },
        { tipo: "pc", nome: "Estado do PC", texto: "Processador, memória, disco e temperatura", icone: "utilities-system-monitor", l: 290, a: 196 },
        { tipo: "notas", nome: "Notas rápidas", texto: "Um papel para apontar coisas", icone: "accessories-text-editor", l: 270, a: 230 }
    ]
    function tipoDe(t) { for (const x of tipos) if (x.tipo === t) return x; return tipos[0]; }

    // ---- guardar e ler ------------------------------------------------------------------------------
    function ler() {
        const t = Sistema.lerTexto(ficheiroConf) || "";
        if (t === confTexto) return;
        confTexto = t;
        let c = {};
        try { c = t ? JSON.parse(t) : {}; } catch (e) { c = {}; }
        if (!Array.isArray(c.lista)) c.lista = [];
        conf = c;
    }
    function gravar(c) {
        const t = JSON.stringify(c, null, 1);
        confTexto = t;
        conf = c;
        Sistema.gravarTexto(ficheiroConf, t);
    }
    function copia() { return JSON.parse(JSON.stringify(conf)); }
    Component.onCompleted: ler()
    Timer { interval: 2000; running: true; repeat: true; onTriggered: widgets.ler() }   // o outro ecrã pode ter mudado

    // os ecrãs ligados agora: um widget de um ecrã desligado aparece no principal
    function ecraLigado(n) {
        const ss = Qt.application.screens;
        for (let i = 0; i < ss.length; i++) if (ss[i].name === n) return true;
        return false;
    }
    readonly property var meus: {
        const r = [];
        for (const w of (conf.lista || []))
            if (w.ecra === ecra || (principal && !ecraLigado(w.ecra))) r.push(w);
        return r;
    }

    function dentro(x, y, l, a) {
        return Qt.point(Math.round(Math.max(8, Math.min(width - l - 8, x))),
                        Math.round(Math.max(44, Math.min(height - a - 70, y))));
    }
    function adicionar(tipo) {
        const t = tipoDe(tipo);
        const p = dentro(ultimoClique.x - t.l / 2, ultimoClique.y - 20, t.l, t.a);
        const c = copia();
        const id = tipo + "-" + Date.now().toString(36);
        c.lista.push({ id: id, tipo: tipo, ecra: ecra, x: p.x, y: p.y });
        gravar(c);
        escolha.visible = false;
        return id;
    }
    function remover(id) {
        const c = copia();
        const w = c.lista.find(x => x.id === id);
        c.lista = c.lista.filter(x => x.id !== id);
        gravar(c);
        if (w && w.tipo === "notas") Sistema.correr("rm -f " + aspas(pastaNotas + "/notas-" + id + ".txt"), function () {});
    }
    function mover(id, x, y, l, a) {
        const c = copia();
        const w = c.lista.find(z => z.id === id);
        if (!w) return;
        const p = dentro(x, y, l, a);
        w.x = p.x; w.y = p.y; w.ecra = ecra;
        gravar(c);
    }
    function aspas(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'"; }

    // ---- escolher um widget novo (botão direito no papel de parede → Adicionar widget…) -------------
    function escolher() { escolha.visible = true; }

    // lembra onde foi o botão direito (o widget novo aparece aí); não fica com o clique
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onPressed: (m) => { widgets.ultimoClique = Qt.point(m.x, m.y); m.accepted = false; }
    }

    Repeater {
        model: widgets.meus
        // o cartão de vidro onde vive cada widget
        delegate: Rectangle {
            id: cartao
            required property var modelData
            readonly property var dados: modelData
            readonly property var tipo: widgets.tipoDe(dados.tipo)
            property bool editando: false
            x: dados.x; y: dados.y
            width: tipo.l
            height: conteudo.item && conteudo.item.altura > 0 ? conteudo.item.altura + 32 : tipo.a
            readonly property bool comVidro: vidroL.status === Loader.Ready
            radius: comVidro ? 26 : 22
            color: comVidro ? "transparent" : Qt.rgba(0.07, 0.06, 0.11, 0.46)
            border.width: comVidro ? 0 : 1
            border.color: Qt.rgba(1, 1, 1, rato.containsMouse || arrasto.active ? 0.28 : 0.12)

            // o vidro líquido (só com essa aparência escolhida)
            Loader {
                id: vidroL
                anchors.fill: parent
                active: widgets.liquido
                source: active ? Qt.resolvedUrl("VidroLiquido.qml") : ""
                onLoaded: {
                    item.papel = Qt.binding(() => widgets.papel);
                    item.zona = Qt.binding(() => Qt.rect(cartao.x, cartao.y, cartao.width, cartao.height));
                }
            }
            opacity: arrasto.active ? 0.85 : 1
            z: arrasto.active ? 10 : 1

            DragHandler {
                id: arrasto
                enabled: !cartao.editando
                acceptedButtons: Qt.LeftButton
                onActiveChanged: if (!active) widgets.mover(cartao.dados.id, cartao.x, cartao.y, cartao.width, cartao.height)
            }
            MouseArea {
                id: rato
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.RightButton
                onClicked: (ev) => {
                    menuWidget.id = cartao.dados.id;
                    menuWidget.tipo = cartao.dados.tipo;
                    menuWidget.cartao = cartao;
                    const p = rato.mapToItem(widgets.fundo ? widgets.fundo.contentItem : widgets, ev.x, ev.y);
                    menuWidget.open(p.x, p.y);
                }
            }
            Loader {
                id: conteudo
                anchors.fill: parent
                anchors.margins: 16
                sourceComponent: cartao.dados.tipo === "relogio" ? compRelogio
                               : cartao.dados.tipo === "musica" ? compMusica
                               : cartao.dados.tipo === "pc" ? compPc : compNotas
                onLoaded: item.cartao = cartao
            }
        }
    }

    C.Menu {
        id: menuWidget
        property string id: ""
        property string tipo: ""
        property var cartao: null
        visualParent: widgets.fundo ? widgets.fundo.contentItem : null
        C.MenuItem { visible: menuWidget.tipo === "relogio"; text: "Mudar a cidade do tempo…"; icon: "mark-location"
                     onClicked: if (menuWidget.cartao) menuWidget.cartao.editando = true }
        C.MenuItem { visible: menuWidget.tipo === "musica"; text: "Abrir o leitor"; icon: "multimedia-player"
                     onClicked: widgets.abrirLeitor() }
        C.MenuItem { text: widgets.conf.aparencia === "liquido" ? "Aparência: vidro escuro" : "Aparência: vidro líquido (como no macOS Tahoe)"
                     icon: "preferences-desktop-theme"; visible: widgets.papel !== null
                     onClicked: widgets.mudarAparencia(widgets.conf.aparencia === "liquido" ? "escuro" : "liquido") }
        C.MenuItem { text: "Adicionar outro widget…"; icon: "list-add"; onClicked: widgets.escolher() }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Remover este widget"; icon: "edit-delete"; onClicked: widgets.remover(menuWidget.id) }
    }

    // ---- textos comuns -------------------------------------------------------------------------------
    component Texto: Text {
        color: "white"
        textFormat: Text.PlainText
        elide: Text.ElideRight
        style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.42)
    }
    readonly property var dias: ["domingo", "segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado"]
    readonly property var meses: ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"]

    // ============ RELÓGIO E TEMPO =====================================================================
    // o tempo vem do Open-Meteo (sem conta nem chave), de 30 em 30 minutos; fica guardado para aparecer logo
    property var tempo: conf.tempo || null
    readonly property var cidade: conf.cidade || null
    property int widgetsDeTempo: 0
    function tempoTexto(c) {
        if (c === 0) return "Céu limpo";
        if (c <= 2) return "Pouco nublado";
        if (c === 3) return "Nublado";
        if (c === 45 || c === 48) return "Nevoeiro";
        if (c >= 51 && c <= 57) return "Chuviscos";
        if (c >= 61 && c <= 67) return "Chuva";
        if (c >= 71 && c <= 77) return "Neve";
        if (c >= 80 && c <= 82) return "Aguaceiros";
        if (c === 85 || c === 86) return "Aguaceiros de neve";
        if (c >= 95) return "Trovoada";
        return "";
    }
    function tempoIcone(c, dia) {
        if (c === 0) return dia ? "weather-clear" : "weather-clear-night";
        if (c <= 2) return dia ? "weather-few-clouds" : "weather-few-clouds-night";
        if (c === 3) return "weather-overcast";
        if (c === 45 || c === 48) return "weather-fog";
        if ((c >= 51 && c <= 57) || (c >= 80 && c <= 82)) return "weather-showers-scattered";
        if (c >= 61 && c <= 67) return "weather-showers";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "weather-snow";
        if (c >= 95) return "weather-storm";
        return "weather-few-clouds";
    }
    function atualizarTempo(forcar) {
        const cd = cidade;
        if (!cd || widgetsDeTempo <= 0) return;
        if (!forcar && tempo && tempo.lat === cd.lat && tempo.lon === cd.lon && Date.now() - (tempo.quando || 0) < 25 * 60000) return;
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + cd.lat + "&longitude=" + cd.lon
                  + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto";
        Sistema.correr("curl -fsS --max-time 7 " + aspas(url), function (saida, codigo) {
            if (codigo !== 0) return;
            try {
                const j = JSON.parse(saida);
                const t = { quando: Date.now(), lat: cd.lat, lon: cd.lon,
                            temp: Math.round(j.current.temperature_2m), cod: j.current.weather_code, dia: j.current.is_day === 1,
                            max: Math.round(j.daily.temperature_2m_max[0]), min: Math.round(j.daily.temperature_2m_min[0]) };
                const c = widgets.copia(); c.tempo = t; widgets.gravar(c);
            } catch (e) {}
        });
    }
    function procurarCidade(nome, depois) {
        const url = "https://geocoding-api.open-meteo.com/v1/search?count=1&language=pt&format=json&name=" + encodeURIComponent(nome);
        Sistema.correr("curl -fsS --max-time 7 " + aspas(url), function (saida, codigo) {
            let r = null;
            try {
                const j = JSON.parse(saida);
                if (j.results && j.results.length) {
                    const x = j.results[0];
                    r = { nome: x.name, pais: x.country || "", lat: Math.round(x.latitude * 100) / 100, lon: Math.round(x.longitude * 100) / 100 };
                }
            } catch (e) {}
            if (r) { const c = widgets.copia(); c.cidade = r; delete c.tempo; widgets.gravar(c); widgets.atualizarTempo(true); }
            depois(r, codigo);
        });
    }
    Timer { interval: 30 * 60000; repeat: true; running: widgets.widgetsDeTempo > 0; onTriggered: widgets.atualizarTempo(false) }

    Component {
        id: compRelogio
        Item {
            id: rel
            property var cartao
            property date agora: new Date()
            Component.onCompleted: { widgets.widgetsDeTempo++; widgets.atualizarTempo(false); }
            Component.onDestruction: widgets.widgetsDeTempo--
            Timer { interval: 1000; running: true; repeat: true; onTriggered: rel.agora = new Date() }
            Texto {
                id: horas
                text: Qt.formatTime(rel.agora, "HH:mm")
                font.pixelSize: 56; font.weight: Font.Light
                anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: -8
            }
            Texto {
                anchors.left: parent.left; anchors.top: horas.bottom; anchors.topMargin: -4
                width: parent.width * 0.55
                text: widgets.dias[rel.agora.getDay()] + ", " + rel.agora.getDate() + " de " + widgets.meses[rel.agora.getMonth()]
                font.pixelSize: 14; opacity: 0.85
                wrapMode: Text.Wrap; maximumLineCount: 2
            }
            // o tempo, à direita
            Column {
                visible: !rel.cartao || !rel.cartao.editando
                anchors.right: parent.right; anchors.top: parent.top
                spacing: 2
                width: parent.width * 0.42
                Row {
                    anchors.right: parent.right
                    spacing: 6
                    visible: widgets.tempo !== null && widgets.cidade !== null
                    C.Icon {
                        width: 40; height: 40
                        source: widgets.tempo ? widgets.tempoIcone(widgets.tempo.cod, widgets.tempo.dia) : ""
                        fallback: "weather-few-clouds"
                    }
                    Texto { text: widgets.tempo ? widgets.tempo.temp + "°" : ""; font.pixelSize: 34; font.weight: Font.Light }
                }
                Texto {
                    visible: widgets.tempo !== null && widgets.cidade !== null
                    anchors.right: parent.right; horizontalAlignment: Text.AlignRight; width: parent.width
                    text: widgets.tempo ? widgets.tempoTexto(widgets.tempo.cod) : ""
                    font.pixelSize: 13; opacity: 0.9
                }
                Texto {
                    visible: widgets.tempo !== null && widgets.cidade !== null
                    anchors.right: parent.right; horizontalAlignment: Text.AlignRight; width: parent.width
                    text: widgets.tempo ? "↑ " + widgets.tempo.max + "°  ↓ " + widgets.tempo.min + "°" : ""
                    font.pixelSize: 12; opacity: 0.8
                }
                Texto {
                    visible: widgets.cidade !== null
                    anchors.right: parent.right; horizontalAlignment: Text.AlignRight; width: parent.width
                    text: widgets.cidade ? widgets.cidade.nome : ""
                    font.pixelSize: 12; opacity: 0.7
                }
                // ainda sem cidade: um convite
                Rectangle {
                    visible: widgets.cidade === null
                    anchors.right: parent.right
                    width: parent.width; height: 58; radius: 12
                    color: convite.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.10)
                    Texto {
                        anchors.fill: parent; anchors.margins: 6
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.Wrap; font.pixelSize: 12
                        text: "Para ver o tempo, escolha a sua cidade"
                    }
                    MouseArea { id: convite; anchors.fill: parent; hoverEnabled: true; onClicked: if (rel.cartao) rel.cartao.editando = true }
                }
            }
            // escrever a cidade
            Column {
                visible: rel.cartao && rel.cartao.editando
                onVisibleChanged: if (visible) { campo.text = widgets.cidade ? widgets.cidade.nome : ""; aviso.text = "";
                                                 Sistema.focarTeclado(widgets.fundo); campo.forceActiveFocus(); campo.selectAll(); }
                anchors.right: parent.right; anchors.top: parent.top
                width: parent.width * 0.48
                spacing: 6
                Texto { text: "A sua cidade:"; font.pixelSize: 12; opacity: 0.85 }
                QQC2.TextField {
                    id: campo
                    width: parent.width; height: 30
                    font.pixelSize: 13; padding: 6
                    placeholderText: "ex.: Lisboa"
                    background: Rectangle { radius: 8; color: "white"; border.color: "#7c4dff"; border.width: 2 }
                    Keys.onEscapePressed: rel.cartao.editando = false
                    onAccepted: {
                        if (!text.trim()) { rel.cartao.editando = false; return; }
                        aviso.text = "A procurar…";
                        widgets.procurarCidade(text.trim(), function (r, codigo) {
                            if (r) { rel.cartao.editando = false; }
                            else aviso.text = codigo !== 0 ? "Sem internet?" : "Não encontrei essa cidade";
                        });
                    }
                }
                Texto { id: aviso; font.pixelSize: 11; opacity: 0.85; width: parent.width; text: "" }
            }
        }
    }

    // ============ A TOCAR AGORA =======================================================================
    // os leitores do sistema (MPRIS): fica o que está a tocar; entre vários, o nosso (Pulsar/Tube) primeiro
    Loader {
        id: leitoresL
        active: widgets.meus.some(w => w.tipo === "musica")
        sourceComponent: Item {
            property alias lista: leitores.lista
            readonly property var p: leitores.p
            C.Mpris2Model { id: modelo }
            QtObject {
                id: leitores
                property var lista: []
                readonly property var p: {
                    let melhor = null, nota = -1;
                    for (const c of lista) {
                        if (!c) continue;
                        const st = c.playbackStatus;
                        let n = st === widgets.aTocar ? 100 : st === widgets.emPausa ? 10 : -1;
                        if (n < 0) continue;
                        if (/music player daemon|mpd|tube|youtube|music|pulsar/i.test((c.identity || "") + " " + (c.desktopEntry || ""))) n += 3;
                        if (n > nota) { nota = n; melhor = c; }
                    }
                    return melhor;
                }
            }
            Instantiator {
                model: modelo
                delegate: QtObject {
                    required property var container
                    Component.onCompleted: leitores.lista = leitores.lista.concat([container])
                    Component.onDestruction: { const c = container; leitores.lista = leitores.lista.filter(x => x !== c); }
                }
            }
        }
    }
    readonly property var leitor: leitoresL.item ? leitoresL.item.p : null
    readonly property int aTocar: 2          // PlaybackStatus.Playing (CarinaeOS.Compat, mpris.h)
    readonly property int emPausa: 3         // PlaybackStatus.Paused
    function abrirLeitor() { if (leitor) leitor.Raise(); }

    Component {
        id: compMusica
        Item {
            id: mus
            property var cartao
            readonly property var p: widgets.leitor
            readonly property bool tocando: p !== null && p.playbackStatus === widgets.aTocar
            readonly property string capa: p && p.artUrl ? p.artUrl : ""
            Rectangle {
                id: moldura
                width: parent.height; height: parent.height; radius: 14
                color: Qt.rgba(1, 1, 1, 0.10)
                clip: true
                Image {
                    id: imgCapa
                    anchors.fill: parent
                    source: mus.capa
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(200, 200)
                    asynchronous: true
                    visible: status === Image.Ready
                }
                C.Icon {
                    visible: !imgCapa.visible
                    anchors.centerIn: parent; width: 44; height: 44
                    source: "audio-x-generic"; fallback: "multimedia-player"
                }
            }
            Column {
                anchors.left: moldura.right; anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Texto { width: parent.width; text: mus.p ? (mus.p.track || mus.p.identity || "A tocar") : "Nada a tocar"; font.pixelSize: 16; font.weight: Font.DemiBold }
                Texto { width: parent.width; text: mus.p ? (mus.p.artist || mus.p.identity || "") : "Ponha música a tocar e aparece aqui"; font.pixelSize: 13; opacity: 0.8 }
                Item { width: 1; height: 6 }
                Row {
                    visible: mus.p !== null
                    spacing: 10
                    Botao { icone: "media-skip-backward"; enabled: mus.p && mus.p.canGoPrevious; onClicado: mus.p.Previous() }
                    Botao { icone: mus.tocando ? "media-playback-pause" : "media-playback-start"; grande: true; onClicado: mus.p.PlayPause() }
                    Botao { icone: "media-skip-forward"; enabled: mus.p && mus.p.canGoNext; onClicado: mus.p.Next() }
                }
            }
        }
    }
    component Botao: Rectangle {
        id: botao
        property string icone
        property bool grande: false
        signal clicado()
        width: grande ? 40 : 32; height: width; radius: width / 2
        color: area.pressed ? Qt.rgba(1, 1, 1, 0.30) : area.containsMouse ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, grande ? 0.14 : 0)
        opacity: enabled ? 1 : 0.4
        C.Icon { anchors.centerIn: parent; width: botao.grande ? 22 : 18; height: width; source: botao.icone; color: "white" }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: botao.clicado() }
    }

    // ============ ESTADO DO PC ========================================================================
    // lido do /proc e do /sys de 3 em 3 segundos (o disco de minuto a minuto); só enquanto o widget existe
    Component {
        id: compPc
        Item {
            id: pc
            property var cartao
            readonly property real altura: colunaPc.implicitHeight
            property var antes: null
            property real cpu: 0
            property real ram: 0
            property string ramTexto: ""
            property real disco: 0
            property string discoTexto: ""
            property string sensor: ""
            property real temp: -1
            property string ligado: ""
            function ler() {
                const st = (Sistema.lerTexto("/proc/stat") || "").split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
                if (st.length >= 4) {
                    const ocioso = st[3] + (st[4] || 0);
                    const total = st.reduce((a, b) => a + b, 0);
                    if (antes) {
                        const dt = total - antes.total;
                        if (dt > 0) cpu = Math.max(0, Math.min(1, 1 - (ocioso - antes.ocioso) / dt));
                    }
                    antes = { total: total, ocioso: ocioso };
                }
                const mi = {};
                for (const l of (Sistema.lerTexto("/proc/meminfo") || "").split("\n")) {
                    const m = l.match(/^(\w+):\s+(\d+)/);
                    if (m) mi[m[1]] = Number(m[2]);
                }
                if (mi.MemTotal) {
                    const usado = mi.MemTotal - (mi.MemAvailable || mi.MemFree || 0);
                    ram = usado / mi.MemTotal;
                    ramTexto = (usado / 1048576).toFixed(1) + " de " + (mi.MemTotal / 1048576).toFixed(1) + " GB";
                }
                if (sensor) {
                    const t = Number((Sistema.lerTexto(sensor) || "").trim());
                    temp = t > 0 ? t / 1000 : -1;
                }
                const up = Number((Sistema.lerTexto("/proc/uptime") || "0").split(" ")[0]);
                const h = Math.floor(up / 3600), mn = Math.floor((up % 3600) / 60);
                ligado = h > 0 ? "Ligado há " + h + " h " + mn + " min" : "Ligado há " + mn + " min";
            }
            function lerDisco() {
                Sistema.correr("df -Pk / | tail -1", function (s) {
                    const c = (s || "").trim().split(/\s+/);
                    if (c.length >= 5) {
                        const total = Number(c[1]), usado = Number(c[2]);
                        if (total > 0) {
                            disco = usado / total;
                            discoTexto = "livres " + ((total - usado) / 1048576).toFixed(0) + " GB";
                        }
                    }
                });
            }
            Component.onCompleted: {
                // o sensor do processador (o primeiro que se conhecer)
                Sistema.correr("for d in /sys/class/hwmon/hwmon*; do n=$(cat $d/name 2>/dev/null); case $n in coretemp|k10temp|zenpower|cpu_thermal|soc_thermal|acpitz) [ -r $d/temp1_input ] && { echo $d/temp1_input; exit 0; };; esac; done; "
                               + "for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/type 2>/dev/null); case $t in x86_pkg_temp|cpu*|acpitz) echo $z/temp; exit 0;; esac; done",
                               function (s) { pc.sensor = (s || "").trim().split("\n")[0] || ""; pc.ler(); });
                ler(); lerDisco();
            }
            Timer { interval: 3000; running: widgets.visible; repeat: true; onTriggered: pc.ler() }
            Timer { interval: 60000; running: widgets.visible; repeat: true; onTriggered: pc.lerDisco() }
            Column {
                id: colunaPc
                anchors.left: parent.left; anchors.right: parent.right
                spacing: 9
                Texto { text: pc.ligado || "Estado do PC"; font.pixelSize: 12; opacity: 0.75 }
                Barra { nome: "Processador"; valor: pc.cpu; texto: Math.round(pc.cpu * 100) + "%" }
                Barra { nome: "Memória"; valor: pc.ram; texto: pc.ramTexto }
                Barra { nome: "Disco"; valor: pc.disco; texto: pc.discoTexto }
                Barra { visible: pc.temp > 0; nome: "Temperatura"; valor: Math.min(1, pc.temp / 100); texto: Math.round(pc.temp) + " °C"; quente: pc.temp >= 80 }
            }
        }
    }
    component Barra: Item {
        id: barra
        property string nome
        property real valor
        property string texto
        property bool quente: false
        width: parent ? parent.width : 200; height: 28
        Texto { text: barra.nome; font.pixelSize: 12; anchors.left: parent.left }
        Texto { text: barra.texto; font.pixelSize: 12; opacity: 0.8; anchors.right: parent.right }
        Rectangle {
            anchors.bottom: parent.bottom; width: parent.width; height: 6; radius: 3
            color: Qt.rgba(1, 1, 1, 0.15)
            Rectangle {
                height: parent.height; radius: 3
                width: Math.max(height, parent.width * Math.max(0, Math.min(1, barra.valor)))
                color: barra.quente || barra.valor >= 0.9 ? "#ff6b6b" : barra.valor >= 0.75 ? "#ffb74d" : "#9f86ff"
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }

    // ============ NOTAS RÁPIDAS =======================================================================
    Component {
        id: compNotas
        Item {
            id: nota
            property var cartao
            readonly property string ficheiro: cartao ? widgets.pastaNotas + "/notas-" + cartao.dados.id + ".txt" : ""
            property bool carregando: false
            onFicheiroChanged: if (ficheiro) { carregando = true; area.text = Sistema.lerTexto(ficheiro) || ""; carregando = false; }
            readonly property bool existe: cartao !== null && (widgets.conf.lista || []).some(w => w.id === cartao.dados.id)
            Texto { id: titulo; text: "Notas"; font.pixelSize: 13; font.weight: Font.DemiBold; opacity: 0.85 }
            QQC2.ScrollView {
                anchors.top: titulo.bottom; anchors.topMargin: 6
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                QQC2.TextArea {
                    id: area
                    wrapMode: TextEdit.Wrap
                    color: "white"
                    font.pixelSize: 14
                    placeholderText: "Escreva aqui…"
                    placeholderTextColor: Qt.rgba(1, 1, 1, 0.45)
                    selectByMouse: true
                    selectionColor: "#7c4dff"
                    background: null
                    padding: 0
                    onPressed: { Sistema.focarTeclado(widgets.fundo); forceActiveFocus(); }
                    onActiveFocusChanged: if (nota.cartao) nota.cartao.editando = activeFocus
                    onTextChanged: if (!nota.carregando) guardar.restart()
                    Keys.onEscapePressed: focus = false
                }
            }
            Timer {
                id: guardar
                interval: 700
                // (uma nota que acabou de ser removida já não se grava)
                onTriggered: if (nota.ficheiro && nota.existe && (Sistema.lerTexto(nota.ficheiro) || "") !== area.text) Sistema.gravarTexto(nota.ficheiro, area.text)
            }
            // para arrastar uma nota enquanto se escreve: pela barra de cima
            MouseArea {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.topMargin: -16; anchors.leftMargin: -16; anchors.rightMargin: -16
                height: 34
                visible: nota.cartao && nota.cartao.editando
                cursorShape: Qt.SizeAllCursor
                onPressed: area.focus = false
            }
        }
    }

    // ---- a janela de escolher (Adicionar widget…) ----------------------------------------------------
    Item {
        id: escolha
        visible: false
        anchors.fill: parent
        z: 50
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: escolha.visible = false }
        Rectangle {
            id: painel
            width: 560; height: 384
            x: Math.max(12, Math.min(widgets.width - width - 12, widgets.ultimoClique.x - width / 2))
            y: Math.max(48, Math.min(widgets.height - height - 80, widgets.ultimoClique.y - 40))
            radius: 24
            color: Qt.rgba(0.10, 0.09, 0.15, 0.92)
            border.color: Qt.rgba(1, 1, 1, 0.18)
            MouseArea { anchors.fill: parent }       // não fecha ao clicar dentro
            Texto { x: 22; y: 18; text: "Adicionar um widget"; font.pixelSize: 18; font.weight: Font.DemiBold }
            Texto { x: 22; y: 44; text: "Ficam no papel de parede, por trás das janelas. Arraste-os para onde quiser."; font.pixelSize: 12; opacity: 0.7 }
            Grid {
                x: 18; y: 76
                columns: 2; spacing: 12
                Repeater {
                    model: widgets.tipos
                    delegate: Rectangle {
                        required property var modelData
                        width: 256; height: 110; radius: 16
                        color: opcao.containsMouse ? Qt.rgba(0.49, 0.30, 1, 0.45) : Qt.rgba(1, 1, 1, 0.07)
                        border.color: opcao.containsMouse ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(1, 1, 1, 0.10)
                        C.Icon { x: 14; y: 16; width: 40; height: 40; source: modelData.icone; fallback: "applications-other" }
                        Texto { x: 66; y: 18; width: parent.width - 80; text: modelData.nome; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Texto { x: 66; y: 42; width: parent.width - 80; text: modelData.texto; font.pixelSize: 12; opacity: 0.75; wrapMode: Text.Wrap; maximumLineCount: 3 }
                        MouseArea { id: opcao; anchors.fill: parent; hoverEnabled: true; onClicked: widgets.adicionar(modelData.tipo) }
                    }
                }
            }
            // a aparência de todos os widgets
            Row {
                x: 22; y: 330
                spacing: 10
                visible: widgets.papel !== null
                Texto { text: "Aparência:"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter; opacity: 0.85 }
                Repeater {
                    model: [{ a: "escuro", t: "Vidro escuro" }, { a: "liquido", t: "Vidro líquido (macOS Tahoe)" }]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool ativo: (widgets.conf.aparencia || "escuro") === modelData.a
                        width: rotulo.implicitWidth + 28; height: 32; radius: 16
                        color: ativo ? "#7c4dff" : pilula.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
                        border.color: ativo ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.14)
                        Texto { id: rotulo; anchors.centerIn: parent; text: modelData.t; font.pixelSize: 13 }
                        MouseArea { id: pilula; anchors.fill: parent; hoverEnabled: true; onClicked: widgets.mudarAparencia(modelData.a) }
                    }
                }
            }
        }
    }
}
