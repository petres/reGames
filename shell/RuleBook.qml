import QtQuick

// The rule book, from the list: one tile per game with its picture (96 px, docs/pictures.md) and its name,
// after the page "Playing together"; each opens that game's rules (RulesPage.qml). Three tiles in a row upright,
// four in landscape. The tiles scroll in steps under the bar (Scroller.qml).
Item {
    id: page
    property var app
    readonly property real u: app.u
    // The entries: the lobby's own page first, then every game of the list.
    readonly property var entries: [{ id: "", title: "Playing together" }].concat(page.app.games)

    Bar {
        id: bar
        app: page.app; title: "Rules"; width: parent.width
        status: "Tap a game to read its rules."
    }
    Scroller {
        id: scroller
        u: page.u
        y: bar.height; width: parent.width; height: parent.height - y
        contentHeight: field.height + 2 * field.margin
        Item {
            id: field
            readonly property int margin: Math.round(40 * page.u)
            x: margin; y: margin
            width: page.width - 2 * margin; height: Math.ceil(page.entries.length / cols) * (tileH + gap) - gap
            readonly property int cols: page.app.landscape ? 4 : 3
            readonly property int gap: Math.round(24 * page.u)
            readonly property int tileW: Math.floor((width - (cols - 1) * gap) / cols)
            readonly property int pad: Math.round(16 * page.u)
            readonly property int picSize: Math.max(96, Math.round(96 * page.u))
            readonly property int tileH: picSize + 2 * pad
            Repeater {
                id: tileRep; readonly property var items: page.entries
                model: items.length
                Rectangle {
                    id: tile
                    readonly property var modelData: tileRep.items[index] || ({ id: "", title: "" })
                    property bool held: false // pressed (Scroller.qml)
                    function press(down) { held = down }
                    function tap() { if (modelData.id === "") page.app.openShell("together"); else page.app.showRules(modelData.id) }
                    x: (index % field.cols) * (field.tileW + field.gap)
                    y: Math.floor(index / field.cols) * (field.tileH + field.gap)
                    width: field.tileW; height: field.tileH
                    radius: Math.round(Theme.radius * page.u); antialiasing: true
                    color: held ? Theme.pressed : Theme.paper
                    border.width: Theme.frame; border.color: Theme.ink
                    GamePic {
                        visible: tile.modelData.id !== ""
                        x: field.pad; y: field.pad; size: field.picSize
                        gameId: tile.modelData.id; title: tile.modelData.title
                    }
                    WaySign {
                        visible: tile.modelData.id === ""
                        x: field.pad + Math.round(12 * page.u); y: field.pad + Math.round(12 * page.u)
                        width: field.picSize - 2 * Math.round(12 * page.u); height: width; kind: "tablets"
                        colour: tile.held ? Theme.paper : Theme.ink
                        fill: tile.held ? Theme.pressed : Theme.paper
                    }
                    Label {
                        x: field.pad + field.picSize + Math.round(20 * page.u)
                        width: tile.width - x - field.pad
                        y: Math.round((tile.height - height) / 2)
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        font.bold: true; font.pixelSize: Math.round(Theme.body * page.u); text: tile.modelData.title
                        color: tile.held ? Theme.paper : Theme.ink
                    }
                }
            }
        }
    }
}
