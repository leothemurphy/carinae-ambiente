pragma Singleton
import QtQuick
QtObject {
    property string casa: "/tmp/casa-teste"
    property string nomeUtilizador: "Leo"
    property string fotoUtilizador: ""
    property var shell: ({})
    property int area: 0
    property int numAreas: 1
    property var _ficheiros: ({})
    function lerTexto(f) { return _ficheiros[f] || ""; }
    function gravarTexto(f, t) { const c = Object.assign({}, _ficheiros); c[f] = t; _ficheiros = c; return true; }
}
