import QtQuick
import Quickshell
import Quickshell.Wayland

// Standalone background extracted from seg6/dotfiles' "folio" shell.
// It draws folio's Picture shader on the Wayland background layer for every
// output, without needing Hyprland or the rest of the folio desktop.
ShellRoot {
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

            color: Theme.bg
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "folio-bg"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            Picture {
                id: picture
                anchors.fill: parent
                now: clock.date
                reach: pointer.containsMouse ? 1 : 0
                pointerX: pointer.mouseX / Math.max(1, window.width) * picture.size.width
                pointerY: pointer.mouseY / Math.max(1, window.height) * picture.size.height
            }

            MouseArea {
                id: pointer
                anchors.fill: parent
                // Hover only: let clicks through to whatever is underneath.
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                onPositionChanged: picture.disturb()
            }
        }
    }
}
