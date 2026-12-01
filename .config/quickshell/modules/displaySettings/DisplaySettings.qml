import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "components"
import qs.services.system
import qs.services.ui
import qs.theme

Rectangle {
    id: root

    implicitWidth: Metrics.displaySettingsWidth
    implicitHeight: Metrics.displaySettingsHeight
    radius: 8
    color: "#1e1e1e"

    Shortcut {
        sequence: "Escape"
        onActivated: UIManager.hideOverlay()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // Top Header: Title + Unsaved Indicator + Discard / Apply Actions
        DisplaySettingsHeader {
            layoutCanvas: layoutCanvas
        }

        // Change Resolution, scale etc
        DisplayInspector {
        }

        DisplayLayoutCanvas {
            id: layoutCanvas

            Layout.fillWidth: true
            Layout.fillHeight: true
        }

    }

}
