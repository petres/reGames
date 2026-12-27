import QtQuick
import "Icons.js" as Icons

// The black bar at the top (remarkKit's look): Back, the title, a status text, then the page's own buttons
// (children, words in white), and as icons Rules, Turn | Redraw, Close. `home`: the list's bar, without Back and Rules. At a table of two tablets (app.together) the name band (shell/PairBand.qml) stands under
// the line, in every game at the same place: the bar grows by it, so a page that lays out from bar.height
// moves down with it. `turn` and `bandText` tell the band whose turn it is and a line of the page's own.
Rectangle {
    id: bar
    property var app
    property string title: ""
    property string status: ""
    property bool home: false
    default property alias extra: extraRow.data
    // The seat to move at a together table; -2: read it from the view (duo.mine, myTurn), -1: nobody.
    property int turn: -2
    property string bandText: ""
    readonly property var lk: home ? null : app.together
    // While this tablet asks for this game (shell/WaitCard.qml), the status of the game under the card says
    // nothing: "Your turn" there would be about the old game, not the one being asked for.
    readonly property bool asking: !!app.hall && app.gameId !== ""
        && ((!!app.hall.asked && app.hall.asked.game === app.gameId) || (app.hall.want !== "" && app.hall.want === app.gameId))
    readonly property int viewTurn: {
        const v = app.view, l = lk
        if (!v || !l || l.state === "ended" || l.over) return -1
        if (v.duo) return v.duo.over ? -1 : v.duo.mine ? l.seat : 1 - l.seat
        if (v.result || v.over === true || v.phase === "over" || v.phase === "end") return -1
        if (v.myTurn === true) return l.seat
        if (v.myTurn === false) return 1 - l.seat
        return -1
    }
    readonly property int lineH: Math.round(Theme.barH * app.u)
    color: Theme.paper
    height: lineH + (band.visible ? band.height + Math.round(24 * app.u) : 0)
    Rectangle {
        id: line
        width: parent.width; height: bar.lineH
        color: Theme.ink
        Btn {
            id: back
            visible: !bar.home
            bar: true; icon: Icons.back; u: bar.app.u; text: "‹ Games"
            height: parent.height
            onClicked: bar.app.back()
        }
        // The title, and the status beside it on up to two lines: the bar stays as high as a button. A status too
        // long for that takes the title's place.
        readonly property int besideW: tools.x - titleLabel.x - titleLabel.width - Math.round(44 * bar.app.u)
        readonly property bool alone: meas.text !== "" && meas.lineCount > 2
        Label {
            id: meas
            visible: false
            width: Math.max(1, line.besideW); wrapMode: Text.Wrap
            font.pixelSize: Math.round(Theme.small * bar.app.u); text: bar.asking ? "" : bar.status
        }
        Label {
            id: titleLabel
            visible: !line.alone
            x: bar.home ? Math.round(46 * bar.app.u) : back.width + Math.round(16 * bar.app.u)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(Math.ceil(implicitWidth), tools.x - x - Math.round(16 * bar.app.u))
            elide: Text.ElideRight; font.bold: true; color: Theme.paper
            font.pixelSize: Math.round((bar.home ? 46 : Theme.body) * bar.app.u); text: bar.title
        }
        Label {
            objectName: "barStatus"
            x: line.alone ? titleLabel.x : titleLabel.x + titleLabel.width + Math.round(28 * bar.app.u)
            anchors.verticalCenter: parent.verticalCenter
            width: tools.x - x - Math.round(16 * bar.app.u)
            visible: text !== "" && width > 0
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Theme.paper
            font.pixelSize: meas.font.pixelSize; text: meas.text
        }
        // The page's own buttons, then Rules and Turn, and always at the right end Redraw and Close.
        Row {
            id: tools
            anchors.right: parent.right
            Row {
                id: extraRow
                onChildrenChanged: { for (let i = 0; i < children.length; i++) if (children[i].bar === false) children[i].bar = true }
            }
            BarLine { u: bar.app.u; visible: extraRow.width > 0 }
            Btn { bar: true; icon: Icons.rules; u: bar.app.u; text: "Rules"; visible: !bar.home && bar.app.gameId !== ""; onClicked: bar.app.showRules(bar.app.gameId) }
            Btn { bar: true; icon: Icons.turn; u: bar.app.u; text: "Turn"; onClicked: bar.app.rotate() }
            BarLine { u: bar.app.u }
            Btn { bar: true; icon: Icons.redraw; u: bar.app.u; text: "Redraw"; keys: "Ctrl+L"; everywhere: true; onClicked: { if (bar.app.diaryNote) bar.app.diaryNote({ do: "redraw" }); bar.app.redraw() } }
            Btn { bar: true; icon: Icons.close; u: bar.app.u; text: "Close"; onClicked: bar.app.closeApp() }
        }
    }
    PairBand {
        id: band
        app: bar.app
        visible: !!bar.lk
        x: Math.round(24 * bar.app.u); y: bar.lineH + Math.round(12 * app.u)
        width: parent.width - 2 * x
        height: Math.round(Theme.touch * bar.app.u)
        lk: bar.lk
        turn: bar.turn === -2 ? bar.viewTurn : bar.turn
        text: bar.lk && (bar.lk.state === "away" || bar.lk.state === "ended") ? "" : bar.bandText
    }
    Rectangle { visible: band.visible; anchors.bottom: parent.bottom; width: parent.width; height: Theme.line; color: Theme.ink }
}
