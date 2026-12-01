import QtQuick
import QtQuick.Controls

Rectangle {
    id: root

    // Expose view helper if parent window wants to read normalized positions on Apply
    property alias view: layoutView

    color: "#252525"
    border.color: "#404040"
    border.width: 1
    clip: true

    Canvas {
        id: grid

        property real tileWidth: layoutView.tileWidth
        property real tileHeight: layoutView.tileHeight
        property real panX: layoutView.sceneX
        property real panY: layoutView.sceneY

        anchors.fill: parent
        onTileWidthChanged: requestPaint()
        onTileHeightChanged: requestPaint()
        onPanXChanged: requestPaint()
        onPanYChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            // 1. Deep modern slate background with subtle center spotlight
            const bgGrad = ctx.createRadialGradient(width * 0.5, height * 0.5, 10, width * 0.5, height * 0.5, Math.max(width, height) * 0.65);
            bgGrad.addColorStop(0, "#23272e");
            bgGrad.addColorStop(1, "#181a1f");
            ctx.fillStyle = bgGrad;
            ctx.fillRect(0, 0, width, height);
            const tw = tileWidth;
            const th = tileHeight;
            if (tw <= 0 || th <= 0)
                return ;

            // Align slot boundaries so monitor centers sit cleanly inside each tile
            const offsetX = ((panX - tw * 0.5) % tw + tw) % tw;
            const offsetY = ((panY - th * 0.5) % th + th) % th;
            // 2. Subtle micro-dot texture inside the canvas for spatial depth
            const dotStep = 24;
            const dotOffX = ((panX % dotStep) + dotStep) % dotStep;
            const dotOffY = ((panY % dotStep) + dotStep) % dotStep;
            ctx.fillStyle = "rgba(255, 255, 255, 0.045)";
            for (let dx = dotOffX; dx < width; dx += dotStep) {
                for (let dy = dotOffY; dy < height; dy += dotStep) {
                    ctx.fillRect(dx - 0.75, dy - 0.75, 1.5, 1.5);
                }
            }
            // 3. Tapered 4-point star flares at every grid junction
            // Arms extend ~42% of tile size so they fade out completely before touching monitor centers
            // 3. Long, razor-thin 4-point star crosshairs at each grid junction
            const armX = tw * 0.44;
            const armY = th * 0.44;
            const waist = 1.6; // Maximum half-thickness right at the junction center (in pixels)
            for (let gx = offsetX - tw; gx <= width + tw; gx += tw) {
                for (let gy = offsetY - th; gy <= height + th; gy += th) {
                    const starGrad = ctx.createRadialGradient(gx, gy, 0, gx, gy, Math.max(armX, armY));
                    starGrad.addColorStop(0, "rgba(170, 205, 255, 0.38)");
                    starGrad.addColorStop(0.3, "rgba(140, 165, 200, 0.16)");
                    starGrad.addColorStop(1, "rgba(140, 165, 200, 0.0)");
                    ctx.fillStyle = starGrad;
                    ctx.beginPath();
                    // Top tip -> right tip
                    ctx.moveTo(gx, gy - armY);
                    ctx.bezierCurveTo(gx, gy - waist, gx + waist, gy, gx + armX, gy);
                    // Right tip -> bottom tip
                    ctx.bezierCurveTo(gx + waist, gy, gx, gy + waist, gx, gy + armY);
                    // Bottom tip -> left tip
                    ctx.bezierCurveTo(gx, gy + waist, gx - waist, gy, gx - armX, gy);
                    // Left tip -> top tip
                    ctx.bezierCurveTo(gx - waist, gy, gx, gy - waist, gx, gy - armY);
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }
    }

    DisplayLayoutView {
        id: layoutView

        anchors.fill: parent
    }

}
