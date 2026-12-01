import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services.system

RowLayout {
    id: root

    property DisplayLayoutCanvas layoutCanvas

    function applyChanges() {
        if (!DisplayConfigManager.hasChanges || DisplayConfigManager.saving)
            return ;

        const normalized = layoutCanvas.view.getNormalizedPositions();
        for (const item of normalized) {
            DisplayConfigManager.updateOutput(item.monitorName, {
                "x": Math.round(item.x),
                "y": Math.round(item.y)
            });
        }
        DisplayConfigManager.apply();
    }

    function discardChanges() {
        if (!DisplayConfigManager.hasChanges || DisplayConfigManager.saving)
            return ;

        DisplayConfigManager.discard();
    }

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
        radius: 6
        color: "#3b2f1e"
        border.color: "#d99b26"
        border.width: 1
        implicitWidth: unsavedLabel.implicitWidth + 16
        implicitHeight: 24

        Label {
            id: unsavedLabel

            anchors.centerIn: parent
            text: "Unsaved changes"
            font.pixelSize: 11
            font.bold: true
            color: "#f5c26b"
        }

    }

    Item {
        Layout.fillWidth: true
    }

    ActionButton {
        text: "Discard (D)"
        enabled: DisplayConfigManager.hasChanges && !DisplayConfigManager.saving
        onClicked: root.discardChanges()
    }

    ActionButton {
        text: DisplayConfigManager.saving ? "Applying..." : "Apply (A)"
        primary: true
        enabled: DisplayConfigManager.hasChanges && !DisplayConfigManager.saving
        onClicked: root.applyChanges()
    }

    component ActionButton: Button {
        id: btn

        property bool primary: false

        implicitHeight: 32
        implicitWidth: Math.max(82, contentItem.implicitWidth + 28)
        leftPadding: 14
        rightPadding: 14

        background: Rectangle {
            radius: 6
            color: {
                if (!btn.enabled)
                    return "#191919";

                if (btn.primary)
                    return btn.pressed ? "#529be0" : (btn.hovered ? "#80beff" : "#6cb4ff");

                return btn.pressed ? "#181818" : (btn.hovered ? "#2c2c2c" : "#1e1e1e");
            }
            border.color: {
                if (!btn.enabled)
                    return "#2c2c2c";

                if (btn.primary)
                    return btn.hovered ? "#99ccff" : "#6cb4ff";

                return btn.hovered ? "#555555" : "#383838";
            }
            border.width: 1

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }

            }

            Behavior on border.color {
                ColorAnimation {
                    duration: 120
                }

            }

        }

        contentItem: Text {
            text: btn.text
            font.pixelSize: 12
            font.bold: true
            color: {
                if (!btn.enabled)
                    return "#555555";

                return btn.primary ? "#12161c" : "#e0e0e0";
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

    }

}
