import QtQuick
import org.kde.plasma.private.volume as Audio

// A separate loader per device drops the previous meter when the default
// changes, including when a headset is unplugged during playback.
Instantiator {
    model: Audio.SourceModel {}
    delegate: Loader {
        id: input
        required property var model
        readonly property var device: model.PulseObject
        active: !!device && device === Audio.Server.defaultSource
                && !device.name.endsWith(".monitor") && !device.muted && device.volume > 0
        sourceComponent: Component {
            Audio.VolumeMonitor { target: input.device }
        }
    }

    readonly property real peak: {
        for (let i = 0; i < count; ++i) {
            const stream = objectAt(i)?.item
            if (stream?.available)
                return Math.max(0, stream.volume)
        }
        return 0
    }
}
