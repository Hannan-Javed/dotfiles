import qs.services.ui
import Quickshell
import Quickshell.Io
import QtQuick

Item {    
    IpcHandler {
        target: "displaySettings"
        function toggleDisplaySettings(): void { UIManager.toggleOverlay(UIManager.overlay.displaySettings) }
        function showDisplaySettings(): void { UIManager.showOverlay(UIManager.overlay.displaySettings) }
        function hideDisplaySettings(): void { UIManager.hideOverlay() }
    }

    LazyLoader {
        id: displaySettingsLoader

        active: UIManager.activeOverlay === UIManager.overlay.displaySettings

        component: Window {
            id: displaySettingsWindow

            color: "transparent"
            flags: Qt.Window | Qt.FramelessWindowHint
            // Provide a hardcoded or calculated fallback sizing if implicit values are 0
            width: switcherContent.implicitWidth
            height: switcherContent.implicitHeight
            title: "Display Settings"
            Component.onCompleted: show()

            DisplaySettings {
                id: switcherContent

                anchors.fill: parent
            }

        }

    }

}
