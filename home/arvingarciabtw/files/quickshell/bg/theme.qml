pragma Singleton
import QtQuick

// Minimal theme for the standalone folio background. The colours match the
// Monokai Pro palette in ../noctalia/palettes/MonokaiPro.json so the wallpaper
// blends with Noctalia's bar and panels.
QtObject {
    id: root

    readonly property var colors: ({
            bg: "#2d2a2e",
            fg: "#fcfcfa",
            dim: "#c1c0c0",
            surface_alt: "#403e41",
            red: "#ff6188",
            blue: "#fc9867",
            cyan: "#78dce8",
            magenta: "#ab9df2",
            yellow: "#ffd866",
            green: "#a9dc76"
        })

    readonly property color bg: colors.bg
    readonly property color fg: colors.fg
    readonly property color dim: colors.dim
    readonly property color signal: colors.red

    // False: ink on paper (monochrome, like the video).
    // True: ordered dither through blue/cyan hues.
    property bool colour: false

    function hue(name: string): color {
        return colors[name] || fg;
    }

    // Folio ticks the shader every 80 ms rather than at the display refresh
    // rate; the dither pattern evolves slowly and this keeps GPU/CPU use low.
    readonly property int tick: 80
    readonly property real step: tick / 1000

    // Used for the day/night transitions in Logic.sky().
    readonly property var who: ({
            latitude: "14.5995"
        })
}
