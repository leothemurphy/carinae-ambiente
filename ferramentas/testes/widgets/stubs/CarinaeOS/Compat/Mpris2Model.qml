import QtQuick
// leitores a fingir: o teste põe aqui um (ajudante.leitor)
ListModel {
    dynamicRoles: true
    Component.onCompleted: if (typeof jogador !== "undefined" && jogador) append({ container: jogador })
}
