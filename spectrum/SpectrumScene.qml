import QtQuick
import org.kde.plasma.private.volume as Audio
import "analysis" as Native

Item {
    id: scene
    property real speed: 1.3
    property real micSensitivity: 1
    property real strength: 1
    property bool animate: true
    property bool audioEnabled: true
    property bool microphoneEnabled: false
    property real phase: 0
    property real seconds: 0
    property real energy: 0
    readonly property var output: Audio.Server.defaultSink
    readonly property var input: Audio.Server.defaultSource
    readonly property string playback: clock.running && audioEnabled && output && !output.muted
        && output.volume > 0 && players.playing ? output.name + ".monitor" : ""
    readonly property string microphone: clock.running && microphoneEnabled && input && !input.muted
        && input.volume > 0 && !input.name.endsWith(".monitor") ? input.name : ""

    // Keep the device lists populated across headset changes.
    Audio.SinkModel {}
    Audio.SourceModel {}
    Instantiator {
        id: players
        model: Audio.SinkInputModel {}
        delegate: QtObject {
            required property var model
            readonly property bool playing: model.DeviceIndex === scene.output?.index
                && !model.Corked && !model.Muted
        }
        readonly property bool playing: {
            for (let i=0; i<count; ++i) {
                if (objectAt(i)?.playing) return true
            }
            return false
        }
    }

    Native.SilkSpectrum {
        id: spectrum
        width: 64
        height: 224
        textureSize: Qt.size(64,224)
    }
    ShaderEffectSource {
        id: signalTexture
        width: 64
        height: 224
        sourceItem: spectrum
        hideSource: true
        visible: false
        textureSize: Qt.size(64,224)
        smooth: true
    }
    Timer {
        id: clock
        interval: 33
        running: scene.visible && scene.animate && scene.speed > 0
        repeat: true
        property double last: 0
        onRunningChanged: {
            last = 0
            if (!running) spectrum.stop()
        }
        onTriggered: {
            const now=Date.now()
            const ms=last ? Math.min(85,Math.max(1,now-last)) : interval
            last=now
            scene.phase+=ms*.00026*scene.speed
            scene.seconds=(scene.seconds+ms*.001)%120
            scene.energy=spectrum.step(scene.playback,scene.microphone,
                                       scene.strength,scene.micSensitivity,ms)
        }
    }

    Rectangle { anchors.fill: parent; color: "#08080f" }
    ShaderEffect {
        anchors.fill: parent
        property real phase: scene.phase
        property real energy: scene.energy
        property vector2d view: Qt.vector2d(width,height)
        fragmentShader: Qt.resolvedUrl("sky.frag.qsb")
    }
    Repeater {
        model: 6
        ShaderEffect {
            anchors.fill: parent
            required property int index
            // All ribbon layers complete an integer number of trips in 100 phase units.
            property real phase: scene.phase % 100
            property real seconds: scene.seconds
            property real band: index % 3
            property real particles: index >= 3 ? 1 : 0
            property vector2d view: Qt.vector2d(width,height)
            property var history: signalTexture
            visible: index < 3 || scene.energy > 0.005
            mesh: GridMesh { resolution: Qt.size(index<3?320:1,145) }
            vertexShader: Qt.resolvedUrl("spectrum.vert.qsb")
            fragmentShader: Qt.resolvedUrl("spectrum.frag.qsb")
        }
    }
}
