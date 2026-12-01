import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Item {
    id: root

    property var workspaceList: []
    property var windowsMap: ({
    })
    property int focusedWindowId: 0
    property var outputs: ({
    })
    property string focusedWindowTitle: "" // Clear by default to show clock centered initially
    property string focusedAppId: ""
    property string resolvingAppId: ""
    property string focusedIconName: ""
    property var iconCache: ({
    })

    function reloadOutputs() {
        outputProcess.running = true;
    }

    function updateTitleAndIcon() {
        if (focusedWindowId === 0) {
            focusedWindowTitle = "";
            focusedIconName = "";
            return ;
        }
        let win = windowsMap[focusedWindowId];
        if (!win) {
            focusedWindowTitle = "";
            return ;
        }
        // first see if window is qs-spawned
        // since app id will be the same (org.quickshell), match title
        switch (win.title) {
        case "Customization Center":
            focusedWindowTitle = win.title;
            focusedIconName = "customizationCenter";
            return ;
        case "App Launcher":
            focusedWindowTitle = win.title;
            focusedIconName = "appLauncher";
            return ;
        case "Display Settings":
            focusedWindowTitle = win.title;
            focusedIconName = "displaySettings";
            return ;
        }
        focusedAppId = win.app_id;
        // cache hit
        if (iconCache.hasOwnProperty(focusedAppId))
            focusedIconName = iconCache[focusedAppId];
        else
            resolveIcon(focusedAppId);
        // check if app id is like org.kde.xxxx first
        let parts = win.app_id.split(".");
        if (parts.length > 1)
            focusedWindowTitle = capitalize(parts[parts.length - 1]);
        else
            focusedWindowTitle = capitalize(win.app_id);
    }

    function capitalize(str) {
        return str.charAt(0).toUpperCase() + str.slice(1);
    }

    function resolveIcon(appId) {
        resolvingAppId = appId;
        iconResolver.command = [Quickshell.shellDir + "/scripts/get-icon-name.sh", appId];
        iconResolver.running = true;
    }

    Component.onCompleted: {
        reloadOutputs();
    }

    Process {
        id: iconResolver

        stdout: SplitParser {
            onRead: (data) => {
                let icon = data.trim();
                iconCache[resolvingAppId] = icon;
                if (focusedAppId === resolvingAppId)
                    focusedIconName = icon;

            }
        }

    }

    // for initial processing
    Process {
        command: ["niri", "msg", "--json", "workspaces"]
        running: true

        stdout: SplitParser {
            onRead: (data) => {
                try {
                    workspaceList = JSON.parse(data);
                } catch (e) {
                }
            }
        }

    }

    Process {
        // used for fetching monitor data

        id: outputProcess

        command: ["niri", "msg", "--json", "outputs"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.outputs = JSON.parse(text); // Automatically triggers onOutputsChanged
                } catch (e) {
                    console.log("Failed parsing outputs:", e);
                }
            }
        }

    }

    Process {
        command: ["niri", "msg", "--json", "windows"]
        running: true

        stdout: SplitParser {
            onRead: (data) => {
                try {
                    let winList = JSON.parse(data);
                    let newMap = {
                    };
                    winList.forEach((w) => {
                        newMap[w.id] = w;
                        if (w.is_focused)
                            focusedWindowId = w.id;

                    });
                    windowsMap = newMap;
                    updateTitleAndIcon();
                } catch (e) {
                }
            }
        }

    }

    // for continously updating
    Process {
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        onRunningChanged: {
            if (!running)
                running = true;

        }

        stdout: SplitParser {
            onRead: (line) => {
                if (!line.trim())
                    return ;

                try {
                    let obj = JSON.parse(line);
                    if (obj.WorkspacesChanged) {
                        workspaceList = obj.WorkspacesChanged.workspaces;
                        reloadOutputs();
                    }
                    if (obj.WindowsChanged) {
                        let newMap = {
                        };
                        obj.WindowsChanged.windows.forEach((w) => {
                            newMap[w.id] = w;
                            if (w.is_focused)
                                focusedWindowId = w.id;

                        });
                        windowsMap = newMap;
                        updateTitleAndIcon();
                    }
                    if (obj.WindowFocusChanged) {
                        let nextId = obj.WindowFocusChanged.id;
                        if (nextId === null) {
                            focusedWindowId = 0;
                            focusedWindowTitle = "";
                        } else {
                            focusedWindowId = nextId;
                            updateTitleAndIcon();
                        }
                    }
                    if (obj.WindowOpenedOrChanged) {
                        let w = obj.WindowOpenedOrChanged.window;
                        let nextMap = Object.assign({
                        }, windowsMap);
                        nextMap[w.id] = w;
                        windowsMap = nextMap;
                        if (w.is_focused) {
                            focusedWindowId = w.id;
                            updateTitleAndIcon();
                        }
                    }
                    if (obj.WindowClosed) {
                        let closedId = obj.WindowClosed.id;
                        let nextMap = Object.assign({
                        }, windowsMap);
                        delete nextMap[closedId];
                        windowsMap = nextMap;
                        if (focusedWindowId === closedId) {
                            focusedWindowId = 0;
                            updateTitleAndIcon();
                        }
                    }
                    if (obj.WorkspaceActivated && obj.WorkspaceActivated.focused) {
                        let activeId = obj.WorkspaceActivated.id;
                        workspaceList = workspaceList.map((ws) => {
                            let copy = Object.assign({
                            }, ws);
                            copy.is_active = (ws.id === activeId);
                            copy.is_focused = (ws.id === activeId);
                            return copy;
                        });
                    }
                    if (obj.WorkspaceActiveWindowChanged && obj.WorkspaceActiveWindowChanged.active_window_id === null) {
                        let activeWs = workspaceList.find((ws) => {
                            return ws.is_active;
                        });
                        if (activeWs && activeWs.id === obj.WorkspaceActiveWindowChanged.workspace_id) {
                            focusedWindowId = 0;
                            focusedWindowTitle = "";
                        }
                    }
                } catch (e) {
                }
            }
        }

    }

}
