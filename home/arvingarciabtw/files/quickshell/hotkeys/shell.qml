pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "parse.js" as Parse

// Hotkey cheat sheet shown by Mod+Shift+Slash. Replaces niri's built-in
// hotkey overlay so it can match the desktop theme and use one font.
ShellRoot {
    id: shellRoot

    property var entries: []
    property bool ready: false
    property real keyColumnWidth: 0
    property real actionColumnWidth: 0

    readonly property string fontFamily: "Fantasque Sans Mono"
    readonly property int fontSize: 16
    readonly property color backgroundColor: "#2d2a2e"
    readonly property color foregroundColor: "#fcfcfa"
    readonly property color borderColor: "#727072"
    readonly property color keyBackgroundColor: "#2d2a2e"
    // Monokai Pro palette (matches the terminal setup).
    readonly property string mutedColor: "#727072"
    readonly property string keyColor: "#ff6188"
    readonly property string superColor: "#ab9df2"
    readonly property string ctrlColor: "#78dce8"
    readonly property string shiftColor: "#ffd866"
    readonly property string altColor: "#fc9867"
    readonly property int padding: 48
    readonly property int columnGap: 96
    readonly property int keyPadH: 6

    function escapeHtml(value) {
        return String(value)
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;");
    }

    function modifierColor(token) {
        if (token === "Super") return shellRoot.superColor;
        if (token === "Ctrl") return shellRoot.ctrlColor;
        if (token === "Shift") return shellRoot.shiftColor;
        if (token === "Alt") return shellRoot.altColor;
        return shellRoot.keyColor;
    }

    function formatKey(key) {
        if (key === "(not bound)") {
            return "<font color=\"" + shellRoot.mutedColor + "\">"
                + escapeHtml(key) + "</font>";
        }
        var parts = key.split(" + ");
        var html = [];
        for (var i = 0; i < parts.length; i++) {
            var color = i === parts.length - 1
                ? shellRoot.keyColor
                : modifierColor(parts[i]);
            html.push("<font color=\"" + color + "\">"
                + escapeHtml(parts[i]) + "</font>");
        }
        return html.join("<font color=\"" + shellRoot.mutedColor + "\"> + </font>");
    }

    TextMetrics {
        id: bodyMetrics
        font.family: shellRoot.fontFamily
        font.pixelSize: shellRoot.fontSize
    }

    function recomputeWidths() {
        var kw = 0;
        var aw = 0;
        for (var i = 0; i < entries.length; i++) {
            bodyMetrics.text = entries[i].key;
            kw = Math.max(kw, bodyMetrics.advanceWidth);
            bodyMetrics.text = entries[i].action;
            aw = Math.max(aw, bodyMetrics.advanceWidth);
        }
        shellRoot.keyColumnWidth = Math.ceil(kw);
        shellRoot.actionColumnWidth = Math.ceil(aw);
    }

    onEntriesChanged: recomputeWidths()

    Process {
        running: true
        command: ["cat", Quickshell.env("HOME") + "/.config/niri/config.kdl"]
        stdout: StdioCollector {
            onStreamFinished: {
                const result = Parse.parseNiriHotkeys(text);
                shellRoot.entries = result.entries;
                // Let the layout settle while the window is still hidden so
                // the first visible frame already has the full list.
                Qt.callLater(function() {
                    shellRoot.ready = true;
                });
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            screen: modelData

            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }

            visible: shellRoot.ready
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "hotkeys"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: shellRoot.ready
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            onVisibleChanged: {
                if (visible) rootItem.forceActiveFocus();
            }

            Item {
                id: rootItem
                anchors.fill: parent
                focus: shellRoot.ready

                Component.onCompleted: {
                    if (shellRoot.ready) rootItem.forceActiveFocus();
                }
                Keys.onPressed: function(event) {
                    Qt.quit();
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onClicked: Qt.quit()
                    onWheel: function(wheel) {
                        Qt.quit();
                    }
                }

                Rectangle {
                    id: card
                    anchors.centerIn: parent
                    width: content.width + shellRoot.padding * 2
                    height: content.implicitHeight + shellRoot.padding * 2
                    color: shellRoot.backgroundColor
                    border.width: 1
                    border.color: shellRoot.borderColor

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onClicked: {}
                        onWheel: function(wheel) {
                            wheel.accepted = true;
                        }
                    }

                    Column {
                        id: content
                        x: shellRoot.padding
                        y: shellRoot.padding
                        width: shellRoot.keyColumnWidth + shellRoot.keyPadH * 2
                            + shellRoot.columnGap + shellRoot.actionColumnWidth
                        spacing: 4

                        Text {
                            width: content.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Important Hotkeys"
                            color: shellRoot.foregroundColor
                            font.family: shellRoot.fontFamily
                            font.pixelSize: shellRoot.fontSize + 1
                            font.bold: true
                        }

                        Item {
                            width: 1
                            height: 12
                        }

                        Repeater {
                            model: shellRoot.entries

                            Row {
                                id: row
                                required property var modelData
                                spacing: shellRoot.columnGap
                                height: actionText.implicitHeight

                                Item {
                                    width: shellRoot.keyColumnWidth + shellRoot.keyPadH * 2
                                    height: row.height

                                    Rectangle {
                                        width: keyText.implicitWidth + shellRoot.keyPadH * 2
                                        height: row.height
                                        color: shellRoot.keyBackgroundColor

                                        Text {
                                            id: keyText
                                            x: shellRoot.keyPadH
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: shellRoot.formatKey(modelData.key)
                                            textFormat: Text.RichText
                                            color: shellRoot.foregroundColor
                                            font.family: shellRoot.fontFamily
                                            font.pixelSize: shellRoot.fontSize
                                        }
                                    }
                                }

                                Text {
                                    id: actionText
                                    text: modelData.action
                                    color: shellRoot.foregroundColor
                                    font.family: shellRoot.fontFamily
                                    font.pixelSize: shellRoot.fontSize
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
