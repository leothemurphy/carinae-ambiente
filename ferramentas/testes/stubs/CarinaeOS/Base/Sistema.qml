pragma Singleton
import QtQuick
QtObject {
    property string casa: "/tmp/casa-teste"
    property string nomeUtilizador: "Leo"
    property string fotoUtilizador: ""
    function lerTexto(f) { return ""; }
    function gravarTexto(f, t) { return true; }
}
