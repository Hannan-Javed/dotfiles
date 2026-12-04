import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services.system

Rectangle {
    id: root

    readonly property var transformOptions: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]

    Layout.fillWidth: true
    implicitHeight: 72
    radius: 8
    color: "#252525"
    border.color: "#383838"
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 20

        // Active Monitor Name Pill
        ColumnLayout {
            spacing: 2
            Layout.minimumWidth: 120
            Layout.fillWidth: true

            Label {
                text: "ACTIVE OUTPUT"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 0.8
                color: "#888888"
            }

            Label {
                Layout.fillWidth: true
                text: DisplayConfigManager.selectedOutputName !== "" ? DisplayConfigManager.selectedOutputName : "None"
                font.pixelSize: 15
                font.bold: true
                color: "#6cb4ff"
                elide: Text.ElideRight
            }

        }

        // Vertical Divider
        Rectangle {
            Layout.fillHeight: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            width: 1
            color: "#383838"
        }

        // Mode (Resolution @ Refresh Rate)
        ColumnLayout {
            spacing: 4
            Layout.preferredWidth: 210

            Label {
                text: "Mode"
                font.pixelSize: 11
                color: "#aaaaaa"
            }

            StyledComboBox {
                id: modeCombo

                function syncCurrentMode() {
                    const out = DisplayConfigManager.selectedOutput;
                    if (!out || !out.mode) {
                        currentIndex = -1;
                        return ;
                    }
                    const modes = out.modes || [];
                    const idx = modes.indexOf(out.mode);
                    currentIndex = idx;
                }

                Layout.fillWidth: true
                enabled: DisplayConfigManager.selectedOutput !== null && !DisplayConfigManager.selectedOutput.off
                model: DisplayConfigManager.selectedOutput ? (DisplayConfigManager.selectedOutput.modes || []) : []
                displayText: {
                    if (currentIndex >= 0)
                        return currentText;

                    return (DisplayConfigManager.selectedOutput && DisplayConfigManager.selectedOutput.mode) ? DisplayConfigManager.selectedOutput.mode : "Default mode";
                }
                onModelChanged: syncCurrentMode()
                Component.onCompleted: syncCurrentMode()
                onActivated: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    DisplayConfigManager.updateDisplay({
                        "mode": currentText
                    });
                }

                Connections {
                    function onSelectedOutputChanged() {
                        modeCombo.syncCurrentMode();
                    }

                    target: DisplayConfigManager
                }

            }

        }

        // Scale Slider (0.50 -> 2.00)
        ColumnLayout {
            spacing: 4
            Layout.fillWidth: true
            Layout.minimumWidth: 180

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: "Scale"
                    font.pixelSize: 11
                    color: "#aaaaaa"
                }

                Item {
                    Layout.fillWidth: true
                }

                Label {
                    text: scaleSlider.value.toFixed(2) + "x"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#6cb4ff"
                }

            }

            Slider {
                id: scaleSlider

                Layout.fillWidth: true
                implicitHeight: 28
                from: 0.5
                to: 2
                stepSize: 0.05
                snapMode: Slider.SnapAlways
                enabled: DisplayConfigManager.selectedOutput !== null && !DisplayConfigManager.selectedOutput.off
                value: DisplayConfigManager.selectedOutput && DisplayConfigManager.selectedOutput.scale !== undefined ? DisplayConfigManager.selectedOutput.scale : 1
                onMoved: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    const rounded = Math.round(value * 100) / 100;
                    DisplayConfigManager.updateDisplay({
                        "scale": rounded
                    });
                }

                background: Rectangle {
                    x: scaleSlider.leftPadding
                    y: scaleSlider.topPadding + scaleSlider.availableHeight / 2 - height / 2
                    width: scaleSlider.availableWidth
                    height: 6
                    radius: 3
                    color: "#1e1e1e"
                    border.color: "#383838"
                    border.width: 1

                    Rectangle {
                        width: scaleSlider.visualPosition * parent.width
                        height: parent.height
                        radius: 3
                        color: scaleSlider.enabled ? "#6cb4ff" : "#555555"
                    }

                }

                handle: Rectangle {
                    x: scaleSlider.leftPadding + scaleSlider.visualPosition * (scaleSlider.availableWidth - width)
                    y: scaleSlider.topPadding + scaleSlider.availableHeight / 2 - height / 2
                    implicitWidth: 16
                    implicitHeight: 16
                    radius: 8
                    color: scaleSlider.pressed ? "#99ccff" : (scaleSlider.hovered ? "#80beff" : "#6cb4ff")
                    border.color: "#1e1e1e"
                    border.width: 2
                }

            }

        }

        // Transform Selector
        ColumnLayout {
            spacing: 4
            Layout.preferredWidth: 150

            Label {
                text: "Transform"
                font.pixelSize: 11
                color: "#aaaaaa"
            }

            StyledComboBox {
                id: transformCombo

                function syncCurrentTransform() {
                    const out = DisplayConfigManager.selectedOutput;
                    const t = (out && out.transform) ? out.transform : "normal";
                    const idx = root.transformOptions.indexOf(t);
                    currentIndex = idx >= 0 ? idx : 0;
                }

                Layout.fillWidth: true
                enabled: DisplayConfigManager.selectedOutput !== null && !DisplayConfigManager.selectedOutput.off
                model: root.transformOptions
                Component.onCompleted: syncCurrentTransform()
                onActivated: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    DisplayConfigManager.updateDisplay({
                        "transform": currentText
                    });
                }

                Connections {
                    function onSelectedOutputChanged() {
                        transformCombo.syncCurrentTransform();
                    }

                    target: DisplayConfigManager
                }

            }

        }

    }

    component StyledComboBox: ComboBox {
        id: combo

        implicitHeight: 32
        leftPadding: 10
        rightPadding: 28

        background: Rectangle {
            radius: 6
            color: combo.enabled ? (combo.hovered || combo.popup.visible ? "#2a2a2a" : "#1e1e1e") : "#191919"
            border.color: combo.popup.visible ? "#6cb4ff" : (combo.hovered && combo.enabled ? "#505050" : "#383838")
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
            text: combo.displayText
            font.pixelSize: 12
            font.bold: true
            color: combo.enabled ? "#e0e0e0" : "#666666"
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: Text {
            x: combo.width - width - 10
            y: (combo.height - height) / 2
            text: "▾"
            font.pixelSize: 12
            color: combo.enabled ? "#aaaaaa" : "#555555"
        }

        delegate: ItemDelegate {
            id: itemDel

            required property var modelData
            required property int index

            width: combo.width
            implicitHeight: 30
            highlighted: combo.highlightedIndex === index

            background: Rectangle {
                radius: 4
                color: itemDel.highlighted ? "#336cb4ff" : (itemDel.hovered ? "#2c2c2c" : "transparent")
            }

            contentItem: Text {
                text: itemDel.modelData
                font.pixelSize: 12
                font.bold: combo.currentIndex === itemDel.index
                color: combo.currentIndex === itemDel.index ? "#6cb4ff" : "#e0e0e0"
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

        }

        popup: Popup {
            y: combo.height + 4
            width: combo.width
            implicitHeight: Math.min(contentItem.implicitHeight + 8, 220)
            padding: 4

            background: Rectangle {
                radius: 6
                color: "#1e1e1e"
                border.color: "#454545"
                border.width: 1
            }

            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: combo.popup.visible ? combo.delegateModel : null
                currentIndex: combo.highlightedIndex

                ScrollIndicator.vertical: ScrollIndicator {
                }

            }

        }

    }

}
