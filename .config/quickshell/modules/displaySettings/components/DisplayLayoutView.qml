import QtQuick
import qs.services.system

Item {
    id: root

    property bool draggingSelected: false
    property real dragOffsetX: 0
    property real dragOffsetY: 0
    readonly property real swapThreshold: Math.min(root.tileWidth, root.tileHeight) * 0.35
    property var displays: DisplayConfigManager.activeDisplays
    // if one monitor, only one slot, else
    // Always 3x3 slots regardless of window size
    readonly property int gridDivisions: (displays && displays.length <= 1) ? 1 : 3
    readonly property real tileWidth: width / gridDivisions
    readonly property real tileHeight: height / gridDivisions
    // Exposed for grid synchronization
    readonly property alias sceneX: scene.x
    readonly property alias sceneY: scene.y
    // Build chained 1-step grid coordinates via BFS so no slots are ever skipped
    property var layoutNodes: []
    readonly property var selectedNode: {
        const found = layoutNodes.find((d) => {
            return d.monitorName === DisplayConfigManager.selectedOutputName;
        });
        return found || (layoutNodes.length > 0 ? layoutNodes[0] : {
            "gridCol": 0,
            "gridRow": 0
        });
    }
    property bool committingLayout: false

    // property var displays: [{
    //     "monitorName": "1",
    //     "mode": "1920x1080@60",
    //     "x": 0,
    //     "y": 0,
    //     "off": false
    // }, {
    //     "monitorName": "2",
    //     "mode": "1920x1080@60",
    //     "x": 2000,
    //     "y": 0,
    //     "off": false
    // }, {
    //     "monitorName": "3",
    //     "mode": "1920x1080@60",
    //     "x": 5000,
    //     "y": 0,
    //     "off": false
    // }, {
    //     "monitorName": "4",
    //     "mode": "1920x1080@60",
    //     "x": 2000,
    //     "y": 4000,
    //     "off": false
    // }, {
    //     "monitorName": "5",
    //     "mode": "1920x1080@60",
    //     "x": 5000,
    //     "y": 6000,
    //     "off": false
    // }]
    function swapNodes(firstName, secondName) {
        if (firstName === secondName)
            return ;

        const next = JSON.parse(JSON.stringify(layoutNodes));
        const a = next.find((n) => {
            return n.monitorName === firstName;
        });
        const b = next.find((n) => {
            return n.monitorName === secondName;
        });
        if (!a || !b)
            return ;

        const col = a.gridCol;
        const row = a.gridRow;
        a.gridCol = b.gridCol;
        a.gridRow = b.gridRow;
        b.gridCol = col;
        b.gridRow = row;
        layoutNodes = next;
        commitPositionsToService(secondName);
    }

    function isLayoutConnected(nodes) {
        if (nodes.length <= 1)
            return true;

        const visited = new Set([0]);
        const queue = [0];
        while (queue.length > 0) {
            const idx = queue.shift();
            const a = nodes[idx];
            for (let i = 0; i < nodes.length; i++) {
                if (visited.has(i))
                    continue;

                const b = nodes[i];
                const dCol = Math.abs(a.gridCol - b.gridCol);
                const dRow = Math.abs(a.gridRow - b.gridRow);
                // Connected if orthogonally adjacent (up/down/left/right)
                // Change to `dCol <= 1 && dRow <= 1` if you also want diagonal-only connections
                if ((dCol === 1 && dRow === 0) || (dCol === 0 && dRow === 1)) {
                    visited.add(i);
                    queue.push(i);
                }
            }
        }
        return visited.size === nodes.length;
    }

    function moveNodeToEmptySlot(monitorName, targetCol, targetRow) {
        const next = JSON.parse(JSON.stringify(layoutNodes));
        const curr = next.find((n) => {
            return n.monitorName === monitorName;
        });
        if (!curr)
            return false;

        curr.gridCol = targetCol;
        curr.gridRow = targetRow;
        // Prevent leaving any monitor disconnected in space
        if (!isLayoutConnected(next))
            return false;

        layoutNodes = next;
        commitPositionsToService(monitorName); // Keep dragged monitor selected (or pass null)
        return true;
    }

    function commitPositionsToService(nextSelectedName) {
        const positions = getNormalizedPositions();
        if (!positions || positions.length === 0)
            return ;

        root.committingLayout = true;
        for (const pos of positions) {
            DisplayConfigManager.updateOutput(pos.monitorName, {
                "x": Math.round(pos.x),
                "y": Math.round(pos.y)
            });
        }
        if (nextSelectedName)
            DisplayConfigManager.selectedOutputName = nextSelectedName;

        root.committingLayout = false;
    }

    function syncMonitorPropertiesAndPositions() {
        if (layoutNodes.length === 0 || !displays || displays.length === 0)
            return ;

        // If the set of active monitors changed (plugged/unplugged), do a full rebuild
        const currentNames = layoutNodes.map((n) => {
            return n.monitorName;
        }).sort().join("|");
        const nextNames = displays.map((d) => {
            return d.monitorName;
        }).sort().join("|");
        if (currentNames !== nextNames)
            return ;

        // Otherwise, keep existing gridCol/gridRow and refresh mode, scale, transform, logicalW, logicalH
        let needsRepack = false;
        const updated = layoutNodes.map((node) => {
            const fresh = displays.find((d) => {
                return d.monitorName === node.monitorName;
            });
            if (!fresh)
                return node;

            const sz = logicalSize(fresh);
            if (sz.w !== node.logicalW || sz.h !== node.logicalH)
                needsRepack = true;

            return Object.assign({
            }, node, fresh, {
                "logicalW": sz.w,
                "logicalH": sz.h
            });
        });
        layoutNodes = updated;
        // If logical dimensions changed (due to transform, scale, or mode), recalculate x/y for all monitors
        if (needsRepack)
            commitPositionsToService(null);

    }

    function trySwapFromDrag(monitorName, dx, dy) {
        const curr = layoutNodes.find((n) => {
            return n.monitorName === monitorName;
        });
        if (!curr)
            return false;

        const absX = Math.abs(dx);
        const absY = Math.abs(dy);
        const diagThreshold = swapThreshold * 0.85;
        let dCol = 0;
        let dRow = 0;
        // Check diagonal drag first when both axes move meaningfully
        if (absX > diagThreshold && absY > diagThreshold) {
            dCol = dx > 0 ? 1 : -1;
            dRow = dy > 0 ? 1 : -1;
        } else if (absX >= absY && absX > swapThreshold)
            dCol = dx > 0 ? 1 : -1;
        else if (absY > absX && absY > swapThreshold)
            dRow = dy > 0 ? 1 : -1;
        if (dCol === 0 && dRow === 0)
            return false;

        const targetCol = curr.gridCol + dCol;
        const targetRow = curr.gridRow + dRow;
        const neighbor = nodeAt(targetCol, targetRow);
        // Case 1: Target slot is occupied -> swap monitors
        if (neighbor) {
            swapNodes(curr.monitorName, neighbor.monitorName);
            return true;
        }
        // Case 2: Target slot is empty -> move there if still adjacent to another monitor
        return moveNodeToEmptySlot(curr.monitorName, targetCol, targetRow);
    }

    function nodeAt(col, row) {
        return layoutNodes.find((n) => {
            return n.gridCol === col && n.gridRow === row;
        });
    }

    function rebuildLayoutNodes() {
        if (!displays || displays.length === 0) {
            layoutNodes = [];
            return ;
        }
        const nodes = displays.map((d) => {
            const sz = logicalSize(d);
            return Object.assign({
            }, d, {
                "logicalW": sz.w,
                "logicalH": sz.h,
                "gridCol": 0,
                "gridRow": 0,
                "visited": false
            });
        });
        const rootIdx = pickBestCenterIndex(nodes);
        nodes[rootIdx].gridCol = 0;
        nodes[rootIdx].gridRow = 0;
        nodes[rootIdx].visited = true;
        const queue = [rootIdx];
        while (queue.length > 0) {
            const currIdx = queue.shift();
            const curr = nodes[currIdx];
            const cx = curr.x ?? 0;
            const cy = curr.y ?? 0;
            const candidates = [];
            for (let i = 0; i < nodes.length; i++) {
                if (nodes[i].visited)
                    continue;

                const other = nodes[i];
                const ox = other.x ?? 0;
                const oy = other.y ?? 0;
                let dCol = 0;
                let dRow = 0;
                if (ox >= cx + curr.logicalW)
                    dCol = 1;
                else if (ox + other.logicalW <= cx)
                    dCol = -1;
                if (oy >= cy + curr.logicalH)
                    dRow = 1;
                else if (oy + other.logicalH <= cy)
                    dRow = -1;
                const gapX = dCol === 1 ? ox - (cx + curr.logicalW) : dCol === -1 ? cx - (ox + other.logicalW) : 0;
                const gapY = dRow === 1 ? oy - (cy + curr.logicalH) : dRow === -1 ? cy - (oy + other.logicalH) : 0;
                candidates.push({
                    "index": i,
                    "dCol": dCol,
                    "dRow": dRow,
                    "dist": Math.hypot(gapX, gapY)
                });
            }
            candidates.sort((a, b) => {
                return a.dist - b.dist;
            });
            for (const c of candidates) {
                const target = nodes[c.index];
                if (target.visited)
                    continue;

                target.gridCol = curr.gridCol + c.dCol;
                target.gridRow = curr.gridRow + c.dRow;
                target.visited = true;
                queue.push(c.index);
            }
        }
        layoutNodes = nodes;
    }

    function logicalSize(d) {
        let w = d.width;
        let h = d.height;
        if ((!w || !h) && d.mode) {
            const match = String(d.mode).match(/^(\d+)x(\d+)/);
            if (match) {
                w = parseInt(match[1], 10);
                h = parseInt(match[2], 10);
            }
        }
        w = w ?? 1920;
        h = h ?? 1080;
        const s = d.scale || 1;
        const isVert = d.transform === "90" || d.transform === "270" || d.transform === "flipped-90" || d.transform === "flipped-270";
        const lw = Math.round(w / s);
        const lh = Math.round(h / s);
        return isVert ? {
            "w": lh,
            "h": lw
        } : {
            "w": lw,
            "h": lh
        };
    }

    // Pick the monitor closest to the geometric center of all monitors as the initial (0, 0) anchor
    function pickBestCenterIndex(items) {
        if (items.length <= 1)
            return 0;

        let sumX = 0;
        let sumY = 0;
        const centers = items.map((d) => {
            const sz = logicalSize(d);
            const cx = (d.x ?? 0) + sz.w / 2;
            const cy = (d.y ?? 0) + sz.h / 2;
            sumX += cx;
            sumY += cy;
            return {
                "cx": cx,
                "cy": cy
            };
        });
        const avgX = sumX / items.length;
        const avgY = sumY / items.length;
        let bestIdx = 0;
        let bestDist = Infinity;
        for (let i = 0; i < centers.length; i++) {
            const dist = Math.hypot(centers[i].cx - avgX, centers[i].cy - avgY);
            if (dist < bestDist) {
                bestDist = dist;
                bestIdx = i;
            }
        }
        return bestIdx;
    }

    // Call this when modifying/applying to pack all monitors tightly starting at (0, 0) with no negative coords
    function getNormalizedPositions() {
        if (layoutNodes.length === 0)
            return [];

        let minCol = Infinity;
        let minRow = Infinity;
        let maxCol = -Infinity;
        let maxRow = -Infinity;
        for (let n of layoutNodes) {
            minCol = Math.min(minCol, n.gridCol);
            minRow = Math.min(minRow, n.gridRow);
            maxCol = Math.max(maxCol, n.gridCol);
            maxRow = Math.max(maxRow, n.gridRow);
        }
        // Compute tight width for each column and tight height for each row
        const colWidths = {
        };
        const rowHeights = {
        };
        for (let n of layoutNodes) {
            colWidths[n.gridCol] = Math.max(colWidths[n.gridCol] || 0, n.logicalW);
            rowHeights[n.gridRow] = Math.max(rowHeights[n.gridRow] || 0, n.logicalH);
        }
        // Accumulate offsets starting from (0, 0)
        const colX = {
        };
        let accX = 0;
        for (let c = minCol; c <= maxCol; c++) {
            colX[c] = accX;
            accX += (colWidths[c] || 0);
        }
        const rowY = {
        };
        let accY = 0;
        for (let r = minRow; r <= maxRow; r++) {
            rowY[r] = accY;
            accY += (rowHeights[r] || 0);
        }
        return layoutNodes.map((n) => {
            return ({
                "monitorName": n.monitorName,
                "x": colX[n.gridCol],
                "y": rowY[n.gridRow],
                "width": n.width,
                "height": n.height,
                "scale": n.scale,
                "transform": n.transform
            });
        });
    }

    function repackFromCurrentGrid() {
        if (root.draggingSelected || root.committingLayout || layoutNodes.length === 0 || !displays || displays.length === 0)
            return ;

        layoutNodes = layoutNodes.map((node) => {
            const fresh = displays.find((d) => {
                return d.monitorName === node.monitorName;
            });
            if (!fresh)
                return node;

            const sz = logicalSize(fresh);
            return Object.assign({
            }, node, fresh, {
                "logicalW": sz.w,
                "logicalH": sz.h
            });
        });
        commitPositionsToService(null);
    }

    Component.onCompleted: rebuildLayoutNodes()
    onDisplaysChanged: {
        if (root.draggingSelected || root.committingLayout)
            return ;

        if (!DisplayConfigManager.hasChanges) {
            rebuildLayoutNodes();
            return ;
        }
        const currentNames = layoutNodes.map((n) => {
            return n.monitorName;
        }).sort().join("|");
        const nextNames = displays.map((d) => {
            return d.monitorName;
        }).sort().join("|");
        if (layoutNodes.length === 0 || currentNames !== nextNames) {
            rebuildLayoutNodes();
            return ;
        }
        // Defer repacking until after activeDisplays finishes updating (prevents binding loop)
        Qt.callLater(root.repackFromCurrentGrid);
    }
    onLayoutNodesChanged: {
        if (layoutNodes.length === 0)
            return ;

        const exists = layoutNodes.some((n) => {
            return n.monitorName === DisplayConfigManager.selectedOutputName;
        });
        if (!exists) {
            const centerNode = layoutNodes.find((n) => {
                return n.gridCol === 0 && n.gridRow === 0;
            }) || layoutNodes[0];
            DisplayConfigManager.selectedOutputName = centerNode.monitorName;
        }
    }

    // Moving scene layer (coordinates of children never change on selection)
    Item {
        id: scene

        x: (root.width / 2) - (root.selectedNode.gridCol * root.tileWidth)
        y: (root.height / 2) - (root.selectedNode.gridRow * root.tileHeight)

        Repeater {
            model: root.layoutNodes

            delegate: MonitorItem {
                id: monitorDelegate

                required property var modelData
                readonly property bool isSelected: modelData.monitorName === DisplayConfigManager.selectedOutputName
                readonly property real baseX: modelData.gridCol * root.tileWidth - visualCenterX
                readonly property real baseY: modelData.gridRow * root.tileHeight - visualCenterY

                monitorName: modelData.monitorName
                monitorTransform: modelData.transform || "normal"
                selected: isSelected
                // Fixed world coordinates based purely on gridCol / gridRow
                x: baseX + (isSelected && root.draggingSelected ? root.dragOffsetX : 0)
                y: baseY + (isSelected && root.draggingSelected ? root.dragOffsetY : 0)
                z: isSelected ? 100 : 1
                slotWidth: root.tileWidth
                slotHeight: root.tileHeight
                // Keep monitor visual inside slot boundaries on smaller windows
                scale: Math.min(1, (root.tileWidth * 0.85) / width, (root.tileHeight * 0.78) / height)

                onClicked: {
                    if (!isSelected)
                        DisplayConfigManager.selectedOutputName = modelData.monitorName;

                }
                onDragStarted: {
                    if (!isSelected)
                        return ;

                    root.dragOffsetX = 0;
                    root.dragOffsetY = 0;
                    root.draggingSelected = true;
                }
                onDragMoved: (dx, dy) => {
                    if (!isSelected || !root.draggingSelected)
                        return ;

                    root.dragOffsetX = dx;
                    root.dragOffsetY = dy;
                }
                onDragEnded: (dx, dy) => {
                    if (!isSelected || !root.draggingSelected)
                        return ;

                    root.draggingSelected = false;
                    root.dragOffsetX = 0;
                    root.dragOffsetY = 0;
                    root.trySwapFromDrag(modelData.monitorName, dx, dy);
                }
                onDragCanceled: {
                    root.draggingSelected = false;
                    root.dragOffsetX = 0;
                    root.dragOffsetY = 0;
                }
            }

        }

        Behavior on x {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }

        }

        Behavior on y {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }

        }

    }

}
