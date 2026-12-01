import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system
pragma Singleton

Item {
    id: root

    // both of these are json mappings from <name>: {config}
    // unsaved copy
    property var workingOutputs: ({
    })
    // from disk
    property var savedOutputs: ({
    })
    // the ui will modify this
    property string selectedOutputName: ""
    property bool loading: false
    property bool saving: false
    readonly property bool hasChanges: JSON.stringify(savedOutputs) !== JSON.stringify(workingOutputs)
    // this is a list of active monitors, as json configs [{monitor1...}, {monitor2...} ]
    readonly property var activeDisplays: Object.values(workingOutputs).filter((d) => {
        return d.active;
    })
    // this will be changed when ui changes selectedOutputName
    readonly property var selectedOutput: selectedOutputName ? workingOutputs[selectedOutputName] : null
    property Timer reloadTimer
    property Connections niriWatcher
    property Process loadConfig
    property Process saveConfigProcess

    function clone(obj) {
        return JSON.parse(JSON.stringify(obj));
    }

    function load() {
        if (Object.keys(Niri.outputs).length === 0) {
            console.log("No outputs available yet");
            reloadTimer.restart();
            return ;
        }
        loading = true;
        loadConfig.stdinEnabled = true;
        loadConfig.running = true;
    }

    // Update any output by name without side-effects on selection
    function updateOutput(outputName, patch) {
        const output = workingOutputs[outputName];
        if (!output)
            return ;

        const next = clone(workingOutputs);
        Object.assign(next[outputName], patch);
        workingOutputs = next;
        console.log("Applied unsaved changes to monitor:", JSON.stringify(root.workingOutputs[outputName]));
    }

    function discard() {
        console.log(JSON.stringify(activeDisplays[0]), JSON.stringify(activeDisplays[1]));
        workingOutputs = clone(savedOutputs);
    }

    // update key-value of selected display
    function updateDisplay(patch) {
        // just a safe measure
        const output = workingOutputs[selectedOutputName];
        if (!output)
            return ;

        const next = clone(workingOutputs);
        Object.assign(next[selectedOutputName], patch);
        workingOutputs = next;
        console.log("Applied unsaved changes to monitor:", JSON.stringify(root.workingOutputs[selectedOutputName]));

    }

    function apply() {
        if (saving)
            return ;

        saving = true;
        saveConfigProcess.stdinEnabled = true;
        saveConfigProcess.running = true;
    }

    // whenever the ui loads up, need to force fetch monitor actvive monitor info
    Component.onCompleted: load()

    reloadTimer: Timer {
        interval: 150
        onTriggered: root.load()
    }

    niriWatcher: Connections {
        function onOutputsChanged() {
            reloadTimer.restart();
        }

        target: Niri
    }

    loadConfig: Process {
        command: ["python3", Quickshell.shellDir + "/scripts/displays/load-display-config.py", "merge"]
        stdinEnabled: true
        onStarted: {
            write(JSON.stringify(Niri.outputs));
            stdinEnabled = false;
        }
        onExited: loading = false

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (data.error) {
                        console.log("Display config error:", data.error);
                        return ;
                    }
                    const prevWorking = root.workingOutputs;
                    const wasDirty = root.hasChanges;
                    root.savedOutputs = root.clone(data);
                    let nextWorking = root.clone(data);
                    if (wasDirty) {
                        // Preserve unsaved edits while syncing current active flags & newly plugged monitors
                        for (const [name, cfg] of Object.entries(prevWorking)) {
                            if (nextWorking[name]) {
                                const isActive = nextWorking[name].active;
                                nextWorking[name] = Object.assign({
                                }, cfg, {
                                    "active": isActive
                                });
                            }
                        }
                    }
                    root.workingOutputs = nextWorking;
                    // Clear selection if monitor disappeared or is no longer active
                    if (root.selectedOutputName && (!nextWorking[root.selectedOutputName] || !nextWorking[root.selectedOutputName].active))
                        root.selectedOutputName = "";

                } catch (e) {
                    console.log("Failed parsing display config:", e);
                }
            }
        }

    }

    saveConfigProcess: Process {
        command: ["python3", Quickshell.shellDir + "/scripts/displays/save-display-config.py"]
        stdinEnabled: true
        onStarted: {
            write(JSON.stringify(root.workingOutputs));
            stdinEnabled = false;
        }
        onExited: (exitCode) => {
            saving = false;
            if (exitCode === 0) {
                root.savedOutputs = root.clone(root.workingOutputs);
                console.log("Saved all unsaved changes to monitors");
            } else {
                console.log("Failed saving display config");
            }
        }
    }

}
