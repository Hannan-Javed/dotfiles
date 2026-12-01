import QtQuick
import QtQuick.Controls
import qs.theme

Item {
    id: root

    property string monitorName: ""
    property string monitorTransform: "normal"
    property bool selected: false
    property real slotWidth: 300
    property real slotHeight: 180
    readonly property bool vertical: monitorTransform === "90" || monitorTransform === "270" || monitorTransform === "flipped-90" || monitorTransform === "flipped-270"
    readonly property real monitorWidth: vertical ? slotWidth * Metrics.slotWidthPercentage / Metrics.monitorAspectRatio : slotWidth * Metrics.slotWidthPercentage
    readonly property real monitorHeight: vertical ? slotWidth * Metrics.slotWidthPercentage : slotWidth * Metrics.slotWidthPercentage / Metrics.monitorAspectRatio
    readonly property real visualCenterX: width / 2
    readonly property real visualCenterY: height / 2

    signal clicked()
    signal dragStarted()
    signal dragMoved(real dx, real dy)
    signal dragEnded(real dx, real dy)
    signal dragCanceled()

    width: slotWidth
    height: slotHeight
    transformOrigin: Item.Center

    Rectangle {
        id: monitorFrame

        anchors.centerIn: parent
        width: root.monitorWidth
        height: root.monitorHeight
        radius: 6
        color: selected ? "#2a3b4c" : "#303030"
        border.width: selected ? 3 : 1
        border.color: selected ? "#6cb4ff" : "#505050"

        Rectangle {
            anchors.fill: parent
            anchors.margins: 8
            color: "#151515"
            border.width: 1
            border.color: "#404040"
        }

    }

    Label {
        id: nameLabel

        anchors.top: monitorFrame.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        text: monitorName
        font.pixelSize: 12
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.selected ? (dragActive ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor

        property bool dragActive: false
        property real pressParentX: 0
        property real pressParentY: 0
        readonly property real dragStartThreshold: 6

        function deltaFromParent(mouse) {
            const p = mapToItem(root.parent, mouse.x, mouse.y);
            return {
                "dx": p.x - pressParentX,
                "dy": p.y - pressParentY
            };
        }

        onPressed: (mouse) => {
            if (!root.selected || !root.parent) {
                dragActive = false;
                return;
            }
            const p = mapToItem(root.parent, mouse.x, mouse.y);
            pressParentX = p.x;
            pressParentY = p.y;
            dragActive = false;
        }

        onPositionChanged: (mouse) => {
            if (!pressed || !root.selected || !root.parent)
                return;
            const d = deltaFromParent(mouse);
            if (!dragActive && Math.hypot(d.dx, d.dy) >= dragStartThreshold) {
                dragActive = true;
                root.dragStarted();
            }
            if (dragActive) {
                root.dragMoved(d.dx, d.dy);
            }
        }

        onReleased: (mouse) => {
            if (dragActive && root.parent) {
                const d = deltaFromParent(mouse);
                dragActive = false;
                root.dragEnded(d.dx, d.dy);
            } else {
                dragActive = false;
                root.clicked();
            }
        }

        onCanceled: {
            const wasDragging = dragActive;
            dragActive = false;
            if (wasDragging) {
                root.dragCanceled();
            }
        }
    }

}