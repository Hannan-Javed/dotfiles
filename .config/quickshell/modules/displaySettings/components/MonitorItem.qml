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
    readonly property bool isFlipped: monitorTransform.startsWith("flipped")
    readonly property real logoRotation: {
        if (monitorTransform === "90" || monitorTransform === "flipped-90")
            return 90;

        if (monitorTransform === "180" || monitorTransform === "flipped-180")
            return 180;

        if (monitorTransform === "270" || monitorTransform === "flipped-270")
            return 270;

        return 0;
    }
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
    onSelectedChanged: standCanvas.requestPaint()

    Rectangle {
        id: monitorFrame

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -6
        width: root.monitorWidth
        height: root.monitorHeight
        radius: 6
        color: selected ? "#2a3b4c" : "#303030"
        border.width: selected ? 3 : 1
        border.color: selected ? "#6cb4ff" : "#505050"

        // Inner screen panel
        Rectangle {
            id: screenPanel

            anchors.fill: parent
            anchors.margins: 8
            radius: 3
            color: "#151515"
            border.width: 1
            border.color: "#404040"
            clip: true

            // Centered distro emblem that reflects transform rotation & flip
            Canvas {
                id: logoCanvas

                anchors.centerIn: parent
                width: Math.min(screenPanel.width, screenPanel.height) * 0.42
                height: width
                rotation: root.logoRotation
                onWidthChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = width;
                    const h = height;
                    ctx.fillStyle = root.selected ? "#6cb4ff" : "#555555";
                    // Stylized Arch-inspired A emblem
                    ctx.beginPath();
                    ctx.moveTo(w * 0.5, h * 0.08);
                    ctx.lineTo(w * 0.9, h * 0.88);
                    ctx.quadraticCurveTo(w * 0.68, h * 0.76, w * 0.58, h * 0.78);
                    ctx.lineTo(w * 0.5, h * 0.56);
                    ctx.lineTo(w * 0.42, h * 0.78);
                    ctx.quadraticCurveTo(w * 0.32, h * 0.76, w * 0.1, h * 0.88);
                    ctx.closePath();
                    ctx.fill();
                }

                transform: Scale {
                    origin.x: logoCanvas.width / 2
                    origin.y: logoCanvas.height / 2
                    xScale: root.isFlipped ? -1 : 1
                }

                Behavior on rotation {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }

                }

            }

        }

    }

    // Rounded triangle monitor stand always anchored at the bottom
    Canvas {
        id: standCanvas

        anchors.top: monitorFrame.bottom
        anchors.topMargin: -1
        anchors.horizontalCenter: monitorFrame.horizontalCenter
        width: 44
        height: 14
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width;
            const h = height;
            const r = 4;
            ctx.fillStyle = root.selected ? "#2a3b4c" : "#303030";
            ctx.strokeStyle = root.selected ? "#6cb4ff" : "#505050";
            ctx.lineWidth = root.selected ? 2 : 1.2;
            // Rounded triangle / flared stand silhouette
            ctx.beginPath();
            ctx.moveTo(w * 0.5 - 6, 0);
            ctx.lineTo(w * 0.5 + 6, 0);
            ctx.lineTo(w - r, h - r);
            ctx.quadraticCurveTo(w, h, w - r * 1.5, h);
            ctx.lineTo(r * 1.5, h);
            ctx.quadraticCurveTo(0, h, r, h - r);
            ctx.closePath();
            ctx.fill();
            ctx.stroke();
        }
    }

    Label {
        id: nameLabel

        anchors.top: standCanvas.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        text: monitorName
        font.pixelSize: 12
        color: root.selected ? "#e0e0e0" : "#aaaaaa"
    }

    MouseArea {
        id: mouseArea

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

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.selected ? (dragActive ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor
        onPressed: (mouse) => {
            if (!root.selected || !root.parent) {
                dragActive = false;
                return ;
            }
            const p = mapToItem(root.parent, mouse.x, mouse.y);
            pressParentX = p.x;
            pressParentY = p.y;
            dragActive = false;
        }
        onPositionChanged: (mouse) => {
            if (!pressed || !root.selected || !root.parent)
                return ;

            const d = deltaFromParent(mouse);
            if (!dragActive && Math.hypot(d.dx, d.dy) >= dragStartThreshold) {
                dragActive = true;
                root.dragStarted();
            }
            if (dragActive)
                root.dragMoved(d.dx, d.dy);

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
            if (wasDragging)
                root.dragCanceled();

        }
    }

}
