// CarinaeOS — clicar num aviso (notificação) leva ao que avisou: traz para a frente a janela do app
// que mandou o aviso; se não houver nenhuma aberta, abre o app.
// O app recebe também o clique ("default", quando o pede) e vai ao sítio certo (a conversa, o separador…);
// a seguir a janela dele vem para a frente (a Gravidade não deixa os apps fazerem-no sozinhos).
// Uso: import "irPara.js" as IrPara  →  IrPara.app(Sistema, aviso, oAppTrata)
.pragma library

function _m(t) { return String(t || "").toLowerCase().trim(); }

function janelaDe(sis, n) {
    var l = sis.janelasAbertas() || [];
    var app = _m(n.app), ic = _m(n.icone);
    var i, j;
    // 1) o mesmo app (nome do .desktop); 2) o mesmo ícone; 3) o nome do app no título da janela
    for (i = 0; i < l.length; i++) { j = l[i]; if (app && _m(j.nomeApp) === app) return j.id; }
    for (i = 0; i < l.length; i++) { j = l[i]; if (ic && ic.indexOf("/") < 0 && _m(j.icone) === ic) return j.id; }
    for (i = 0; i < l.length; i++) { j = l[i]; if (app.length > 2 && _m(j.titulo).indexOf(app) >= 0) return j.id; }
    return 0;
}

function _aspas(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'"; }

function app(sis, n, oAppTrata) {
    if (!n) return;
    // quando o app trata do clique, dá-lhe um instante para abrir o sítio certo antes de trazer a janela
    sis.correr(oAppTrata ? "sleep 0.35" : "true", function () {
        var id = janelaDe(sis, n);
        if (id) { sis.ativarJanela(id); return; }
        if (oAppTrata || !n.app) return;      // o app abre a janela dele sozinho
        // nenhuma janela: abrir o app pelo nome (o .desktop com esse Name=)
        sis.executar("n=" + _aspas(n.app) + "; for d in \"$HOME/.local/share/applications\" /usr/local/share/applications /usr/share/applications "
                     + "/var/lib/flatpak/exports/share/applications \"$HOME/.local/share/flatpak/exports/share/applications\"; do "
                     + "f=$(grep -lx \"Name=$n\" \"$d\"/*.desktop 2>/dev/null | head -1); "
                     + "[ -n \"$f\" ] && { gio launch \"$f\" 2>/dev/null || gtk-launch \"$(basename \"$f\" .desktop)\"; exit 0; }; done");
    });
}
