import QtQuick
import org.kde.plasma.private.volume as Audio

// Keep the optional Plasma Audio dependency out of the main scene. Only
// monitor the default output while at least one player on it is active.
Item {
    id: meter
    readonly property var output: Audio.Server.defaultSink
    readonly property real peak: stream.item?.available ? Math.max(0, stream.item.volume) : 0

    Instantiator {
        id: players
        model: Audio.SinkInputModel {}
        delegate: QtObject {
            required property var model
            readonly property bool playing: model.DeviceIndex === meter.output?.index
                                             && !model.Corked && !model.Muted
        }
        readonly property bool playing: {
            for (let i = 0; i < count; ++i) {
                if (objectAt(i)?.playing)
                    return true
            }
            return false
        }
    }

    // An open meter can keep a PipeWire device awake even after a song
    // stops. Destroying it also clears the last peak before the next song.
    Loader {
        id: stream
        active: !!meter.output && !meter.output.muted && meter.output.volume > 0 && players.playing
        sourceComponent: Component {
            Audio.VolumeMonitor { target: meter.output }
        }
    }
}
