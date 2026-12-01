import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services.system

Rectangle {
    id: root

    readonly property var transformOptions: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]

    Layout.fillWidth: true
    implicitHeight: 68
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

            Label {
                text: "ACTIVE OUTPUT"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 0.8
                color: "#888888"
            }

            Label {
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

            ComboBox {
                id: modeCombo

                Layout.fillWidth: true
                implicitHeight: 32
                enabled: DisplayConfigManager.selectedOutputName !== "" && !DisplayConfigManager.selectedOutput.oof
                model: DisplayConfigManager.selectedOutput ? (DisplayConfigManager.selectedOutput.modes || []) : []
                displayText: {
                    if (currentIndex >= 0)
                        return currentText;

                    return (DisplayConfigManager.selectedOutput && DisplayConfigManager.selectedOutput.mode) ? DisplayConfigManager.selectedOutput.mode : "Default mode";
                }
                onActivated: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    DisplayConfigManager.updateDisplay({
                        "mode": currentText
                    });
                }

                Connections {
                    function onSelectedOutputChanged() {
                        if (!DisplayConfigManager.selectedOutput || !DisplayConfigManager.selectedOutput.mode) {
                            modeCombo.currentIndex = -1;
                            return ;
                        }
                        const modes = DisplayConfigManager.selectedOutput.modes || [];
                        modeCombo.currentIndex = modes.indexOf(DisplayConfigManager.selectedOutput.mode);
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
                    color: "#e0e0e0"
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
                enabled: DisplayConfigManager.selectedOutput && !DisplayConfigManager.selectedOutput.off
                // Keep synced with selected output's working scale (default 1.0)
                value: DisplayConfigManager.selectedOutput && DisplayConfigManager.selectedOutput.scale !== undefined ? DisplayConfigManager.selectedOutput.scale : 1
                onMoved: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    const rounded = Math.round(value * 100) / 100;
                    DisplayConfigManager.updateDisplay({
                        "scale": rounded
                    });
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

            ComboBox {
                id: transformCombo

                Layout.fillWidth: true
                implicitHeight: 32
                enabled: DisplayConfigManager.selectedOutput && !DisplayConfigManager.selectedOutput.off
                model: root.transformOptions
                currentIndex: {
                    const t = (DisplayConfigManager.selectedOutput && DisplayConfigManager.selectedOutput.transform) ? DisplayConfigManager.selectedOutput.transform : "normal";
                    const idx = root.transformOptions.indexOf(t);
                    return idx >= 0 ? idx : 0;
                }
                onActivated: {
                    if (!DisplayConfigManager.selectedOutput)
                        return ;

                    DisplayConfigManager.updateDisplay({
                        "transform": currentText
                    });
                }
            }

        }

    }

}
