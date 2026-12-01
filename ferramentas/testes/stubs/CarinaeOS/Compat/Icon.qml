// (para os testes) um ícone a fingir: um quadrado de cor tirada do nome
import QtQuick
Rectangle {
    property var source: ""
    property bool isMask: false
    property var fallback: ""
    property bool roundToIconSize: false
    property bool active: false
    property bool animated: false
    property color color: "#888"
    radius: width * 0.22
    readonly property string s: String(source)
    function h(t) { let x = 0; for (let i = 0; i < t.length; i++) x = (x * 31 + t.charCodeAt(i)) % 360; return x; }
    gradient: Gradient {
        GradientStop { position: 0; color: isMask ? parent.color : Qt.hsla(h(s) / 360, 0.65, 0.62, 1) }
        GradientStop { position: 1; color: isMask ? parent.color : Qt.hsla(h(s) / 360, 0.7, 0.45, 1) }
    }
}
