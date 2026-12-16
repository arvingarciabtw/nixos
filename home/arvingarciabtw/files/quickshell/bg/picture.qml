pragma ComponentBehavior: Bound
import QtQuick
import "logic.js" as Logic

ShaderEffect {
    id: picture
    property date now: new Date()
    property real time: 0
    property real clock: 0
    property real light: Logic.sky(now, Theme.who.latitude).light
    // Folio speeds the picture up while music is playing. The standalone
    // background has no media singleton, so it moves at its normal pace.
    property real gale: 0
    property real reach: 0
    property real stir: 0
    property real pointerX: 0
    property real pointerY: 0
    property point pointer: Qt.point(pointerX, pointerY)
    property size size: Qt.size(640, Math.max(1, Math.round(640 * height / Math.max(1, width))))
    property color ink: Theme.fg
    property color paper: Theme.bg
    property color low: Theme.hue("blue")
    property color high: Theme.hue("cyan")
    property real colour: Theme.colour ? 1 : 0
    function disturb(): void {
        settle.restart();
    }
    visible: GraphicsInfo.api !== GraphicsInfo.Software
    fragmentShader: Qt.resolvedUrl("picture.frag.qsb")
    Behavior on light {
        NumberAnimation {
            duration: 4000
        }
    }
    Behavior on gale {
        NumberAnimation {
            duration: 2500
            easing.type: Easing.InOutSine
        }
    }
    Behavior on reach {
        NumberAnimation {
            duration: 500
            easing.type: Easing.OutCubic
        }
    }
    Behavior on pointerX {
        SmoothedAnimation {
            velocity: 520
        }
    }
    Behavior on pointerY {
        SmoothedAnimation {
            velocity: 520
        }
    }
    NumberAnimation {
        id: settle
        target: picture
        property: "stir"
        from: 1
        to: 0
        duration: 1600
        easing.type: Easing.OutQuad
    }
    Timer {
        interval: Theme.tick
        running: picture.visible && picture.opacity > 0
        repeat: true
        onTriggered: {
            picture.time += Theme.step * (1 + 1.4 * picture.gale);
            picture.clock += Theme.step;
        }
    }
}
