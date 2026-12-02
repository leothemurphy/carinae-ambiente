/*
    CarinaeOS — widgets na área de trabalho, por trás das janelas (como no Android). Cada widget é um
    ficheiro em widgets/ (Relogio, Analogico, Calendario, Musica, Pc, Rede, Som, Casa, Notas, Tarefas,
    Temporizador, Contagem, Fotos, Pastas). Botão direito no papel de parede → "Adicionar widget…".
    Arrastam-se para onde se quiser (cada ecrã tem os seus); botão direito num widget: configurar,
    aparência (vidro escuro ou vidro líquido), remover. Guardado em ~/.config/carinaeos/widgets.json (as
    notas em ~/.config/carinaeos/widgets/notas-ID.txt). Igual em X11 e Wayland. Sem widgets não corre nada.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import CarinaeOS.Base
import CarinaeOS.Compat as C

Item {
    id: widgets

    property var fundo                       // a janela do papel de parede
    property Item papel: null                // a imagem do papel de parede (para o vidro líquido)
    property string ajudanteCasa: "/usr/local/lib/carinaeos/widgets-casa.py"   // o widget Casa fala com o HA por aqui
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

    // os widgets que há: tipo (= ficheiro widgets/Nome.qml), nome, texto, ícone, largura e altura
    readonly property var tipos: [
        { tipo: "relogio", qml: "Relogio", nome: "Relógio e tempo", texto: "As horas, a data e o tempo lá fora", icone: "preferences-system-time", l: 330, a: 134 },
        { tipo: "analogico", qml: "Analogico", nome: "Relógio de ponteiros", texto: "Um relógio redondo, com segundos", icone: "clock", l: 190, a: 190 },
        { tipo: "calendario", qml: "Calendario", nome: "Calendário", texto: "O mês, com o dia de hoje marcado", icone: "office-calendar", l: 300, a: 270 },
        { tipo: "musica", qml: "Musica", nome: "A tocar agora", texto: "A capa e os botões do que está a tocar", icone: "multimedia-player", l: 350, a: 132 },
        { tipo: "pc", qml: "Pc", nome: "Estado do PC", texto: "Processador, memória, disco e temperatura", icone: "utilities-system-monitor", l: 290, a: 196 },
        { tipo: "rede", qml: "Rede", nome: "Rede", texto: "Velocidade a descer e a subir, e o IP", icone: "network-wired", l: 290, a: 170 },
        { tipo: "som", qml: "Som", nome: "Som", texto: "O volume e silenciar, à mão", icone: "audio-volume-high", l: 260, a: 110 },
        { tipo: "casa", qml: "Casa", nome: "Casa", texto: "Sensores, luzes, interruptores e cenas do Home Assistant", icone: "go-home", l: 340, a: 160 },
        { tipo: "notas", qml: "Notas", nome: "Notas rápidas", texto: "Um papel para apontar coisas", icone: "accessories-text-editor", l: 270, a: 230 },
        { tipo: "tarefas", qml: "Tarefas", nome: "Tarefas", texto: "Uma lista para ir marcando", icone: "checkbox", l: 280, a: 200 },
        { tipo: "temporizador", qml: "Temporizador", nome: "Temporizador", texto: "Conta o tempo e avisa no fim", icone: "chronometer", l: 330, a: 142 },
        { tipo: "contagem", qml: "Contagem", nome: "Contagem", texto: "Quantos dias faltam para uma data", icone: "view-calendar-day", l: 240, a: 160 },
        { tipo: "fotos", qml: "Fotos", nome: "Fotos", texto: "As suas fotos, a passar", icone: "folder-pictures", l: 320, a: 220 },
        { tipo: "pastas", qml: "Pastas", nome: "Pastas", texto: "Atalhos para as pastas de sempre", icone: "folder", l: 330, a: 200 }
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

    // mudar as definições de um widget (a cidade, as tarefas, o que mostrar da Casa…) ou as de todos
    function mudar(id, valores) {
        const c = copia();
        const w = c.lista.find(z => z.id === id);
        if (!w) return;
        for (const k in valores) { if (valores[k] === null) delete w[k]; else w[k] = valores[k]; }
        gravar(c);
    }
    function mudarGeral(valores) {
        const c = copia();
        for (const k in valores) { if (valores[k] === null) delete c[k]; else c[k] = valores[k]; }
        gravar(c);
    }
    readonly property var dias: ["domingo", "segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado"]
    readonly property var meses: ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"]

    // ---- os widgets deste ecrã: uma lista que se atualiza no sítio (mudar um não refaz os outros) -----
    ListModel { id: modelo }
    onMeusChanged: {
        const ids = meus.map(x => x.id);
        for (let i = modelo.count - 1; i >= 0; i--)
            if (ids.indexOf(modelo.get(i).wid) < 0) modelo.remove(i);
        for (const x of meus) {
            const j = JSON.stringify(x);
            let i = 0;
            while (i < modelo.count && modelo.get(i).wid !== x.id) i++;
            if (i < modelo.count) { if (modelo.get(i).json !== j) modelo.setProperty(i, "json", j); }
            else modelo.append({ wid: x.id, json: j });
        }
    }

    // ---- o que está a tocar (MPRIS), partilhado pelos widgets "A tocar agora" --------------------------
    Loader {
        id: leitoresL
        active: widgets.meus.some(x => x.tipo === "musica")
        sourceComponent: Item {
            readonly property var p: leitores.p
            C.Mpris2Model { id: modeloMpris }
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
                model: modeloMpris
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

    // ---- escolher um widget novo (botão direito no papel de parede → Adicionar widget…) -------------
    function escolher() { escolha.visible = true; }

    // lembra onde foi o botão direito (o widget novo aparece aí); não fica com o clique
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onPressed: (m) => { widgets.ultimoClique = Qt.point(m.x, m.y); m.accepted = false; }
    }

    Repeater {
        model: modelo
        // o cartão onde vive cada widget (vidro escuro ou vidro líquido)
        delegate: Rectangle {
            id: cartao
            required property string wid
            required property string json
            readonly property var dados: JSON.parse(json)
            readonly property var tipo: widgets.tipoDe(dados.tipo)
            property bool editando: false
            readonly property var conteudoItem: conteudo.item
            x: dados.x; y: dados.y
            width: tipo.l
            height: conteudo.item && conteudo.item.altura > 0 ? conteudo.item.altura + 32 : tipo.a
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            readonly property bool comVidro: vidroL.status === Loader.Ready
            radius: comVidro ? 28 : 22
            color: comVidro ? "transparent" : Qt.rgba(0.07, 0.06, 0.11, 0.46)
            border.width: comVidro ? 0 : 1
            border.color: Qt.rgba(1, 1, 1, rato.containsMouse || arrasto.active ? 0.28 : 0.12)
            z: arrasto.active ? 10 : 1

            Loader {
                id: vidroL
                anchors.fill: parent
                active: widgets.liquido
                source: active ? Qt.resolvedUrl("VidroLiquido.qml") : ""
                onLoaded: {
                    item.papel = Qt.binding(() => widgets.papel);
                    item.zona = Qt.binding(() => Qt.rect(cartao.x, cartao.y, cartao.width, cartao.height));
                    item.raio = Qt.binding(() => cartao.radius);
                }
            }
            DragHandler {
                id: arrasto
                enabled: !cartao.editando
                acceptedButtons: Qt.LeftButton
                onActiveChanged: if (!active) widgets.mover(cartao.wid, cartao.x, cartao.y, cartao.width, cartao.height)
            }
            MouseArea {
                id: rato
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.RightButton
                onClicked: (ev) => {
                    menuWidget.id = cartao.wid;
                    menuWidget.cartao = cartao;
                    const p = rato.mapToItem(widgets.fundo ? widgets.fundo.contentItem : widgets, ev.x, ev.y);
                    menuWidget.open(p.x, p.y);
                }
            }
            Loader {
                id: conteudo
                anchors.fill: parent
                anchors.margins: 16
                Component.onCompleted: setSource(Qt.resolvedUrl("widgets/" + cartao.tipo.qml + ".qml"), { w: widgets, cartao: cartao })
            }
        }
    }

    C.Menu {
        id: menuWidget
        property string id: ""
        property var cartao: null
        readonly property var item: cartao ? cartao.conteudoItem : null
        readonly property string textoConf: item && item.textoConfigurar ? item.textoConfigurar : ""
        visualParent: widgets.fundo ? widgets.fundo.contentItem : null
        C.MenuItem { visible: menuWidget.textoConf !== ""; text: menuWidget.textoConf; icon: "configure"
                     onClicked: if (menuWidget.item) menuWidget.item.configurar() }
        C.MenuItem { text: widgets.conf.aparencia === "liquido" ? "Aparência: vidro escuro" : "Aparência: vidro líquido"
                     icon: "preferences-desktop-theme"; visible: widgets.papel !== null
                     onClicked: widgets.mudarAparencia(widgets.conf.aparencia === "liquido" ? "escuro" : "liquido") }
        C.MenuItem { text: "Adicionar outro widget…"; icon: "list-add"; onClicked: widgets.escolher() }
        C.MenuItem { separator: true }
        C.MenuItem { text: "Remover este widget"; icon: "edit-delete"; onClicked: widgets.remover(menuWidget.id) }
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
            width: Math.min(widgets.width - 24, 760)
            height: Math.min(widgets.height - 130, 600)
            x: Math.max(12, Math.min(widgets.width - width - 12, widgets.ultimoClique.x - width / 2))
            y: Math.max(48, Math.min(widgets.height - height - 80, widgets.ultimoClique.y - 40))
            radius: 24
            color: Qt.rgba(0.10, 0.09, 0.15, 0.94)
            border.color: Qt.rgba(1, 1, 1, 0.18)
            MouseArea { anchors.fill: parent }       // não fecha ao clicar dentro
            Text { x: 22; y: 18; text: "Adicionar um widget"; color: "white"; font.pixelSize: 18; font.weight: Font.DemiBold }
            Text { x: 22; y: 44; text: "Ficam no papel de parede, por trás das janelas. Arraste-os para onde quiser."; color: "white"; font.pixelSize: 12; opacity: 0.7 }
            Flickable {
                id: lista
                x: 16; y: 74
                width: parent.width - 32; height: parent.height - 74 - 62
                contentHeight: grelha.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Grid {
                    id: grelha
                    columns: Math.max(1, Math.floor((lista.width + 10) / 240))
                    spacing: 10
                    Repeater {
                        model: widgets.tipos
                        delegate: Rectangle {
                            required property var modelData
                            width: (lista.width - (grelha.columns - 1) * 10) / grelha.columns; height: 92; radius: 16
                            color: opcao.containsMouse ? Qt.rgba(0.49, 0.30, 1, 0.45) : Qt.rgba(1, 1, 1, 0.07)
                            border.color: opcao.containsMouse ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(1, 1, 1, 0.10)
                            C.Icon { x: 14; y: 14; width: 38; height: 38; source: modelData.icone; fallback: "applications-other" }
                            Text { x: 62; y: 14; width: parent.width - 74; text: modelData.nome; color: "white"; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold }
                            Text { x: 62; y: 36; width: parent.width - 74; text: modelData.texto; color: "white"; opacity: 0.75; font.pixelSize: 12
                                   wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                            MouseArea { id: opcao; anchors.fill: parent; hoverEnabled: true; onClicked: widgets.adicionar(modelData.tipo) }
                        }
                    }
                }
            }
            // a aparência de todos os widgets
            Row {
                x: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 16
                spacing: 10
                visible: widgets.papel !== null
                Text { text: "Aparência:"; color: "white"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter; opacity: 0.85 }
                Repeater {
                    model: [{ a: "escuro", t: "Vidro escuro" }, { a: "liquido", t: "Vidro líquido" }]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool ativo: (widgets.conf.aparencia || "escuro") === modelData.a
                        width: rotulo.implicitWidth + 28; height: 32; radius: 16
                        color: ativo ? "#7c4dff" : pilula.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
                        border.color: ativo ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.14)
                        Text { id: rotulo; anchors.centerIn: parent; text: modelData.t; color: "white"; font.pixelSize: 13 }
                        MouseArea { id: pilula; anchors.fill: parent; hoverEnabled: true; onClicked: widgets.mudarAparencia(modelData.a) }
                    }
                }
            }
        }
    }
}
