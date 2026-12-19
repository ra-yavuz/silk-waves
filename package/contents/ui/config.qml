import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: root
    twinFormLayouts: parentLayout
    property alias formLayout: root
    property alias cfg_Speed: speed.value
    property alias cfg_PauseWhenCovered: pause.checked
    property alias cfg_AudioEnabled: reactive.checked
    property alias cfg_MicrophoneEnabled: microphone.checked
    property alias cfg_MicSensitivity: sensitivity.value
    property alias cfg_AudioStrength: strength.value

    Controls.SpinBox {
        id: speed
        Kirigami.FormData.label: qsTr("Motion speed (%)")
        from: 0
        to: 300
        stepSize: 10
        editable: true
    }
    ColumnLayout {
        Kirigami.FormData.label: qsTr("React to")
        Controls.CheckBox {
            id: reactive
            text: qsTr("Desktop audio")
        }
        Controls.CheckBox {
            id: microphone
            text: qsTr("Microphone")
        }
        Controls.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 17
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: microphone.checked
                ? qsTr("Uses the default microphone while the waves move. No audio is saved.")
                : qsTr("Uncheck both for a steady flow without sound.")
        }
    }
    Controls.SpinBox {
        id: sensitivity
        Kirigami.FormData.label: qsTr("Mic sensitivity (%)")
        enabled: microphone.checked
        from: 10
        to: 300
        stepSize: 10
        editable: true
    }
    Controls.SpinBox {
        id: strength
        Kirigami.FormData.label: qsTr("Audio response (%)")
        enabled: reactive.checked || microphone.checked
        from: 10
        to: 200
        stepSize: 10
        editable: true
    }
    Controls.CheckBox {
        id: pause
        text: qsTr("Pause behind maximized windows")
    }
}
