import QtQuick
Rectangle { property var source; property string fallback; radius: 12; color: String(source).indexOf("folder") >= 0 ? "#6fa8ff" : "#e8e4f5"
    Text { anchors.centerIn: parent; text: String(parent.source).split("-").pop().substring(0, 6); font.pixelSize: 10 } }
