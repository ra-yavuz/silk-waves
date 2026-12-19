import QtQuick

Loader {
    id: host
    property real speed: 1.3
    property real micSensitivity: 1
    property real strength: 1
    property bool animate: true
    property bool audioEnabled: true
    property bool microphoneEnabled: false
    property bool fallback: false
    source: fallback ? "SilkWaves.qml" : "SpectrumScene.qml"
    onStatusChanged: if (status === Loader.Error && !fallback) fallback = true
    onLoaded: {
        item.speed = Qt.binding(() => host.speed)
        item.micSensitivity = Qt.binding(() => host.micSensitivity)
        item.strength = Qt.binding(() => host.strength)
        item.animate = Qt.binding(() => host.animate)
        item.audioEnabled = Qt.binding(() => host.audioEnabled)
        item.microphoneEnabled = Qt.binding(() => host.microphoneEnabled)
    }
}
