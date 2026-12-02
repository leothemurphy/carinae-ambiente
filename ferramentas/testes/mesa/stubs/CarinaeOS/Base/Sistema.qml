pragma Singleton
import QtQuick
// Sistema a fingir para os testes: lê/grava ficheiros e corre comandos a sério (pelo "ajudante" do Python)
QtObject {
    property string casa: ajudante.casa
    property var shell: ({})
    property int area: 0
    property int numAreas: 1
    function lerTexto(f) { return ajudante.ler(f); }
    function gravarTexto(f, t) { return ajudante.gravar(f, t); }
    function correr(cmd, depois) { const s = ajudante.correr(cmd); if (depois) depois(s); }
    function executar(cmd) { ajudante.registar(cmd); }
    function focarTeclado(j) {}
}
