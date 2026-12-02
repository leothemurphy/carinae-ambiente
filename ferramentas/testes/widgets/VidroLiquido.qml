/*
    CarinaeOS — o "vidro líquido" dos widgets (à maneira do macOS Tahoe): o papel de parede que está por
    trás do widget, desfocado e mais vivo, com um véu claro, um brilho em cima e uma orla de luz.
    Fica num ficheiro à parte: se faltar o módulo QtQuick.Effects, os widgets ficam com o vidro escuro.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Effects

Item {
    id: vidro
    property Item papel                 // a imagem do papel de parede
    property rect zona                  // o pedaço do papel que está por trás do widget
    property real raio: 26

    // sombra suave por baixo (dá a ideia de o vidro estar a flutuar)
    Rectangle {
        x: 2; y: 7; width: parent.width - 4; height: parent.height - 4
        radius: vidro.raio
        color: Qt.rgba(0, 0, 0, 0.16)
    }
    Rectangle {
        x: 0; y: 3; width: parent.width; height: parent.height
        radius: vidro.raio
        color: Qt.rgba(0, 0, 0, 0.10)
    }
    ShaderEffectSource {
        id: fonte
        anchors.fill: parent
        sourceItem: vidro.papel
        sourceRect: vidro.zona
        visible: false
        live: true
    }
    Item {
        id: forma
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: vidro.raio; color: "black" }
    }
    MultiEffect {
        anchors.fill: parent
        source: fonte
        blurEnabled: true
        blur: 1.0
        blurMax: 40
        blurMultiplier: 0.6
        saturation: 0.45
        brightness: 0.10
        maskEnabled: true
        maskSource: forma
    }
    // o véu claro do vidro
    Rectangle { anchors.fill: parent; radius: vidro.raio; color: Qt.rgba(1, 1, 1, 0.12) }
    // o brilho de cima (a luz a bater no vidro)
    Rectangle {
        anchors.fill: parent; radius: vidro.raio
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.26) }
            GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.06) }
            GradientStop { position: 0.75; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.07) }
        }
    }
    // a orla de luz: forte em cima, quase nada em baixo
    Rectangle {
        anchors.fill: parent; radius: vidro.raio
        color: "transparent"
        border.width: 1.5
        border.color: Qt.rgba(1, 1, 1, 0.38)
    }
    Rectangle {
        anchors.fill: parent; radius: vidro.raio
        color: "transparent"
        border.width: 1.5
        border.color: Qt.rgba(1, 1, 1, 0.5)
        // só a metade de cima tem a orla mais clara
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: metadeCima
            maskSpreadAtMin: 1.0
        }
    }
    Item {
        id: metadeCima
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "black" }
                GradientStop { position: 0.4; color: "transparent" }
            }
        }
    }
}
