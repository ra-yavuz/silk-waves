import QtQuick

Item {
    id: scene
    property real phase: 0
    property real speed: 1.3
    property bool animate: true
    property bool audioEnabled: true
    property bool microphoneEnabled: false
    property real micSensitivity: 1
    property real strength: 1
    property real energy: 0
    property vector4d ripple: Qt.vector4d(0, 0, 0, 0)
    property real ceiling: 0.16
    property real averageLevel: 0

    Loader {
        id: audio
        active: clock.running && scene.audioEnabled
        source: "PlaybackMeter.qml"
    }

    Loader {
        id: microphone
        active: clock.running && scene.microphoneEnabled
        source: "MicrophoneMeter.qml"
    }

    // Ignore quiet room noise, then lift voice peaks into the music range.
    // Taking the larger peak avoids counting speaker sound twice.
    readonly property real micLevel: Math.min(1, 2.5 * Math.max(0,
        (microphone.item?.peak ?? 0) * micSensitivity - 0.012))
    readonly property real peak: Math.max(audio.item?.peak ?? 0, micLevel)

    // Follow playback dynamics across quiet and loud tracks. The slow
    // envelope opens the ribbons. Sharp rises travel out from the middle
    // through four successive, smoothed samples of the same pulse.
    function advance(ms, peak) {
        phase += ms * 0.00026 * speed
        if (peak <= 0 && energy === 0 && ripple.w === 0 && ripple.x === 0)
            return
        const input = Math.max(0, peak - 0.001)
        ceiling = Math.max(input, 0.09, ceiling * Math.exp(-ms / 2100))
        const level = input / ceiling
        const rise = Math.max(0, level - 1.08 * averageLevel - 0.025)
        averageLevel += (level - averageLevel) * (1 - Math.exp(-ms / 285))
        const swell = Math.min(1.45, strength * Math.sqrt(level))
        energy += (swell - energy) * (1 - Math.exp(-ms / (swell > energy ? 85 : 320)))
        const hit = Math.min(1.4, strength * 2.3 * rise)
        const p = ripple
        const head = p.x + (hit - p.x) * (1 - Math.exp(-ms / (hit > p.x ? 32 : 135)))
        const a = 1 - Math.exp(-ms / 85)
        ripple = Qt.vector4d(head, p.y + a * (head - p.y), p.z + a * (p.y - p.z),
                             p.w + a * (p.z - p.w))
        if (input === 0 && energy < 0.001 && ripple.length() < 0.001) {
            energy = averageLevel = 0
            ceiling = 0.16
            ripple = Qt.vector4d(0, 0, 0, 0)
        }
    }

    // Advance by elapsed wall time, with no accumulated jump after a pause.
    Timer {
        id: clock
        interval: 33
        repeat: true
        running: scene.visible && scene.animate && scene.speed > 0
        property double last: 0
        onRunningChanged: last = 0
        onTriggered: {
            const now = Date.now()
            const ms = last ? Math.min(80, Math.max(0, now-last)) : interval
            last = now
            scene.advance(ms, scene.peak)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#08080f"
    }

    ShaderEffect {
        anchors.fill: parent
        property real phase: scene.phase
        property real energy: scene.energy
        property vector4d ripple: scene.ripple
        property vector2d view: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("sky.frag.qsb")
    }

    Repeater {
        model: 3
        ShaderEffect {
            anchors.fill: parent
            required property int index
            property real phase: scene.phase
            property real energy: scene.energy
            property vector4d ripple: scene.ripple
            property vector2d view: Qt.vector2d(width, height)
            property real band: index
            // Stay under Qt Quick's 16-bit index limit, even on wide monitors.
            mesh: GridMesh { resolution: Qt.size(320, 145) }
            vertexShader: Qt.resolvedUrl("silk.vert.qsb")
            fragmentShader: Qt.resolvedUrl("silk.frag.qsb")
        }
    }
}
