import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services.system

RowLayout {
    id: root

    property DisplayLayoutCanvas layoutCanvas

    Layout.fillWidth: true
    spacing: 10

    Label {
        text: "Display Layout"
        font.pixelSize: 22
        font.bold: true
        color: "#f0f0f0"
    }

    // Subtle pill shown only when workingOutputs differs from live config
    Rectangle {
        visible: DisplayConfigManager.hasChanges
        radius: 4
        color: "#3b2f1e"
        border.color: "#d99b26"
        border.width: 1
        implicitWidth: unsavedLabel.implicitWidth + 14
        implicitHeight: 24

        Label {
            id: unsavedLabel

            anchors.centerIn: parent
            text: "Unsaved changes"
            font.pixelSize: 11
            color: "#f5c26b"
        }

    }

    Item {
        Layout.fillWidth: true
    }

    Button {
        text: "Discard"
        enabled: DisplayConfigManager.hasChanges
        onClicked: DisplayConfigManager.discard()
    }

    Button {
        text: "Apply"
        highlighted: DisplayConfigManager.hasChanges
        enabled: DisplayConfigManager.hasChanges
        onClicked: {
            const normalized = layoutCanvas.view.getNormalizedPositions();
            for (const item of normalized) {
                DisplayConfigManager.updateOutput(item.monitorName, {
                    "x": Math.round(item.x),
                    "y": Math.round(item.y)
                });
            }
            DisplayConfigManager.apply();
        }
    }

}
