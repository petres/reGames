import QtQuick

// An icon of the bar, drawn from its SVG path (Icons.js).
Canvas {
    property string path: ""
    property color colour: "black"
    readonly property string look: [path, colour, width, height].join(",")
    onLookChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        g.scale(width / 24, height / 24)
        g.fillStyle = colour
        g.fillRule = Qt.OddEvenFill
        g.path = path
        g.fill()
    }
}
