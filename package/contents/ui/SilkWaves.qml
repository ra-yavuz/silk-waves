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

    // Each meter excites its own damped wave. Keep the two histories separate
    // so a quiet syllable still makes a ripple during loud playback.
    component Wave: QtObject {
        // Hold brief peaks that arrive between animation frames.
        property real peak: 0
        property real pending: 0
        onPeakChanged: pending = Math.max(pending, peak)

        property real ceiling: 0.16
        property real previous: 0
        property real energy: 0
        property real position: 0
        property real velocity: 0
        property int remaining: 0
        property var samples: Array(16).fill(0)
        property matrix4x4 trace: Qt.matrix4x4(0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,0)

        function step(input, gain) {
            if (input === 0 && remaining === 0)
                return
            // Adapt to the track's overall level, retaining the differences
            // between consecutive peaks even at high microphone sensitivity.
            ceiling = Math.max(0.10, input, ceiling * 0.981)
            const level = input / (0.055 + 0.87 * ceiling)
            const change = level - previous
            previous = level
            const target = Math.tanh(level * gain)
            energy += (target - energy) * (target > energy ? 0.40 : 0.16)

            // Rotate by 36 degrees and damp every 40 ms. A rising edge
            // launches a crest, followed by a trough and a smaller echo.
            const old = position
            position = 0.62 * old - 0.45 * velocity + change * (change > 0 ? 1.35 : 0.55)
            velocity = 0.45 * old + 0.62 * velocity
            if (input > 0 || Math.abs(position) + Math.abs(velocity) > 0.002) {
                remaining = 16
            } else {
                position = velocity = 0
                if (--remaining === 0) {
                    energy = 0
                    ceiling = 0.16
                }
            }

            // Pack 16 signed displacements into one Qt Quick shader uniform.
            const s = samples
            s.pop()
            s.unshift(Math.tanh(position * gain))
            trace = Qt.matrix4x4(s[0],s[1],s[2],s[3], s[4],s[5],s[6],s[7],
                                 s[8],s[9],s[10],s[11], s[12],s[13],s[14],s[15])
        }
    }

    Wave {
        id: playback
        peak: audio.item?.peak ?? 0
    }
    Wave {
        id: voice
        peak: microphone.item?.peak ?? 0
    }
    readonly property real energy: Math.min(1, playback.energy + voice.energy)
    property real elapsed: 0

    // Plasma supplies 25 peaks per second. Keep the propagation speed
    // independent of frame rate and the speed of the background drift.
    function advance(ms, outputPeak, micPeak) {
        phase += ms * 0.00026 * speed
        let time = elapsed + ms
        while (time >= 40) {
            time -= 40
            const music = Math.max(outputPeak, playback.pending)
            const mic = Math.max(micPeak, voice.pending)
            playback.pending = voice.pending = 0
            playback.step(Math.max(0, music - 0.001), strength)
            voice.step(2.5 * Math.max(0, mic * micSensitivity - 0.012), strength)
        }
        elapsed = time
    }

    Timer {
        id: clock
        interval: 33
        repeat: true
        running: scene.visible && scene.animate && scene.speed > 0
        property double last: 0
        onRunningChanged: {
            last = 0
            playback.pending = voice.pending = 0
        }
        onTriggered: {
            const now = Date.now()
            const ms = last ? Math.min(80, Math.max(0, now-last)) : interval
            last = now
            scene.advance(ms, playback.peak, voice.peak)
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
        property vector2d view: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("sky.frag.qsb")
    }

    Repeater {
        model: 3
        ShaderEffect {
            anchors.fill: parent
            required property int index
            property real phase: scene.phase % 100
            property real subframe: scene.elapsed / 40
            property vector2d levels: Qt.vector2d(playback.energy, voice.energy)
            property matrix4x4 outgoing: playback.trace
            property matrix4x4 incoming: voice.trace
            property vector2d view: Qt.vector2d(width, height)
            property real band: index
            // Stay under Qt Quick's 16-bit index limit, even on wide monitors.
            mesh: GridMesh { resolution: Qt.size(320, 145) }
            vertexShader: Qt.resolvedUrl("silk.vert.qsb")
            fragmentShader: Qt.resolvedUrl("silk.frag.qsb")
        }
    }
}
