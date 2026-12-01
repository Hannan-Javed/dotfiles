import QtQuick
import QtQuick.Controls

Rectangle {
    id: root

    color: "#252525"
    border.color: "#404040"
    border.width: 1
    clip: true

    // Expose view helper if parent window wants to read normalized positions on Apply
    property alias view: layoutView

    Canvas {
        id: grid

        anchors.fill: parent

        property real tileWidth: layoutView.tileWidth
        property real tileHeight: layoutView.tileHeight
        property real panX: layoutView.sceneX
        property real panY: layoutView.sceneY

        onTileWidthChanged: requestPaint()
        onTileHeightChanged: requestPaint()
        onPanXChanged: requestPaint()
        onPanYChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();

            ctx.fillStyle = "#252525";
            ctx.fillRect(0, 0, width, height);

            if (tileWidth <= 0 || tileHeight <= 0)
                return;

            // Align slot borders with the moving scene so slot centers match tile centers
            const halfTileW = tileWidth / 2;
            const halfTileH = tileHeight / 2;
            const startX = (((panX - halfTileW) % tileWidth) + tileWidth) % tileWidth;
            const startY = (((panY - halfTileH) % tileHeight) + tileHeight) % tileHeight;

            ctx.strokeStyle = "#353535";
            ctx.lineWidth = 1;

            for (let x = startX; x <= width; x += tileWidth) {
                ctx.beginPath();
                ctx.moveTo(x, 0);
                ctx.lineTo(x, height);
                ctx.stroke();
            }

            for (let y = startY; y <= height; y += tileHeight) {
                ctx.beginPath();
                ctx.moveTo(0, y);
                ctx.lineTo(width, y);
                ctx.stroke();
            }

        }
    }

    DisplayLayoutView {
        id: layoutView
        anchors.fill: parent
    }
}
