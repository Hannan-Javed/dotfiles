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

    focus: true
    implicitWidth: Metrics.displaySettingsWidth
    implicitHeight: Metrics.displaySettingsHeight
    radius: 8
    color: "#1e1e1e"

    // pressing these will apply changes
    Shortcut {
        sequences: ["Ctrl+S", "S", "A"]
        enabled: DisplayConfigManager.hasChanges && !DisplayConfigManager.saving
        onActivated: header.applyChanges()
    }

    Shortcut {
        sequences: ["Ctrl+Z", "D"]
        enabled: DisplayConfigManager.hasChanges && !DisplayConfigManager.saving
        onActivated: header.discardChanges()
    }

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
            id: header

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
