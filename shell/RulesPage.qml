import QtQuick
import "Icons.js" as Icons

// The rules of one game (games/<id>/rules.md): one text that scrolls in steps under the bar (Scroller.qml); on a
// keyboard cover Right, Down or Space go a view on, Left or Up back. The reader runs no timer.
// main.qml opens it over the game (app.showRules) and pauses the game while it is open. Format: docs/development.md.
Rectangle {
    id: reader
    property var app
    property string gameId: ""
    readonly property real u: app.u
    color: Theme.paper

    property string title: ""
    property var blocks: []   // {kind: "h" | "p" | "li", text}
    property bool missing: false
    // Games with pictures after the text (games/<id>/RulePics.qml: properties u and width, its own height). Only
    // these look the file up, so the other games do no failed lookup.
    readonly property var picGames: ["xiangqi"]
    property var pics: null

    readonly property int bodySize: Math.round(Theme.big * u)
    readonly property int headSize: Math.round(Theme.title * u)
    readonly property int gap: Math.round(22 * u)        // between paragraphs
    readonly property int headGap: Math.round(40 * u)    // above a heading that does not start the text
    readonly property int indent: Math.round(56 * u)     // a list line: the dot, then the text
    readonly property int textW: Math.min(Math.round(1400 * u), width - 2 * Math.round(80 * u))

    function gameTitle(id) {
        for (const g of app.games) if (g.id === id) return g.title
        return id
    }

    // Plain paragraphs, "- " list lines and "## " headings; line 1 "# " is the title. Lines of one
    // paragraph join with a space; an empty line ends it.
    function parse(text) {
        const out = []
        let para = null
        for (const raw of String(text).replace(/\r/g, "").split("\n")) {
            const line = raw.trim()
            if (line === "") { para = null; continue }
            if (line.startsWith("## ")) { out.push({ kind: "h", text: line.slice(3).trim() }); para = null }
            else if (line.startsWith("# ")) { if (title === "") title = line.slice(2).trim(); para = null }
            else if (line.startsWith("- ")) { para = { kind: "li", text: line.slice(2).trim() }; out.push(para) }
            else if (para && para.kind === "p") para.text += " " + line
            else { para = { kind: "p", text: line }; out.push(para) }
        }
        return out
    }

    function spaceAbove(kind, first) { return first ? 0 : kind === "h" ? headGap : gap }

    // build.sh packs games/<id>/rules.md as games/<id>/Rules.qml: an object whose `text` is the file.
    // Qt 6 reads no qrc file by XMLHttpRequest. The path is relative to this file, like the game pages:
    // AppLoad puts the app under its own qrc prefix. No file, or an empty one: "No rules written yet."
    function load() {
        title = ""; blocks = []; missing = false
        scroller.toTop()
        if (pics) { pics.destroy(); pics = null }
        if (gameId === "") return
        if (picGames.indexOf(gameId) >= 0) {
            const pc = Qt.createComponent(Qt.resolvedUrl("../games/" + gameId + "/RulePics.qml"))
            const o = pc.status === Component.Ready ? pc.createObject(picBox) : null
            if (o) {
                o.u = Qt.binding(() => reader.u)
                o.width = Qt.binding(() => picBox.width)
                pics = o
            }
        }
        let text = ""
        const c = Qt.createComponent(Qt.resolvedUrl("../games/" + gameId + "/Rules.qml"))
        if (c.status === Component.Ready) {
            const o = c.createObject(null)
            if (o) { text = String(o.text || ""); o.destroy() }
        }
        blocks = parse(text)
        missing = blocks.length === 0
        if (title === "") title = gameTitle(gameId)
    }

    onGameIdChanged: load()

    // Takes every tap and key, so nothing reaches the game below.
    MouseArea { anchors.fill: parent }
    Item {
        id: keys
        focus: true
        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_Space) scroller.page(1)
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) scroller.page(-1)
            // Escape closes; Backspace does nothing here, as on every page without letters (helper/keys_test.go).
            else if (e.key === Qt.Key_Escape) reader.app.closeRules()
            e.accepted = true
        }
    }
    // While open the rules hold the keys (Keyboard.qml): the page's buttons behind them do not answer.
    onVisibleChanged: if (visible) { Keyboard.take(reader); keys.forceActiveFocus() } else Keyboard.give(reader)
    Component.onCompleted: if (visible) { Keyboard.take(reader); keys.forceActiveFocus() }
    Component.onDestruction: Keyboard.give(reader)

    // ---- the bar: Back, the game's picture and title, Redraw and Close ----
    Rectangle {
        id: head
        width: parent.width; height: Math.round(Theme.barH * reader.u)
        color: Theme.ink
        Btn {
            id: closeBtn
            bar: true; icon: Icons.back; u: reader.u
            text: reader.app.gameId !== "" ? "Back to the game" : "Back"
            onClicked: reader.app.closeRules()
        }
        Label {
            anchors.left: closeBtn.right; anchors.leftMargin: Math.round(16 * reader.u)
            anchors.right: tools.left; anchors.rightMargin: Math.round(16 * reader.u)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight; font.bold: true; font.pixelSize: Math.round(Theme.body * reader.u); color: Theme.paper
            text: "Rules: " + reader.title
        }
        Row {
            id: tools
            anchors.right: parent.right
            Btn {
                bar: true; icon: Icons.redraw; u: reader.u; text: "Redraw"
                onClicked: { if (reader.app.diaryNote) reader.app.diaryNote({ do: "redraw" }); reader.app.redraw() }
            }
            Btn { bar: true; icon: Icons.close; u: reader.u; text: "Close"; onClicked: reader.app.closeApp() }
        }
    }

    // ---- the text ----
    Scroller {
        id: scroller
        objectName: "rulesScroller"
        u: reader.u
        anchors.top: head.bottom; anchors.bottom: parent.bottom; width: parent.width
        contentHeight: words.y + words.height + Math.round(60 * reader.u)
        Column {
            id: words
            x: Math.round((parent.width - reader.textW) / 2); y: Math.round(50 * reader.u); width: reader.textW
            Item {
                width: parent.width; height: headPic.height + Math.round(36 * reader.u)
                GamePic { id: headPic; size: Math.round(144 * reader.u); gameId: reader.gameId; title: reader.title }
                Label {
                    x: headPic.width + Math.round(32 * reader.u); width: parent.width - x
                    y: Math.round((headPic.height - height) / 2)
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    font.bold: true; font.pixelSize: Math.round(Theme.title * reader.u); text: reader.title
                }
            }
            Label {
                visible: reader.missing
                width: parent.width; wrapMode: Text.Wrap
                font.pixelSize: reader.bodySize
                text: "No rules written yet."
            }
            Repeater {
                model: reader.blocks
                Item {
                    width: reader.textW
                    readonly property int above: reader.spaceAbove(modelData.kind, index === 0)
                    height: above + txt.implicitHeight
                    Label {
                        visible: modelData.kind === "li"
                        y: parent.above; x: Math.round(8 * reader.u)
                        font.pixelSize: reader.bodySize; font.bold: true; lineHeight: 1.15
                        text: "•"
                    }
                    Label {
                        id: txt
                        y: parent.above
                        x: modelData.kind === "li" ? reader.indent : 0
                        width: parent.width - x
                        wrapMode: Text.Wrap; lineHeight: 1.15
                        font.bold: modelData.kind === "h"
                        font.pixelSize: modelData.kind === "h" ? reader.headSize : reader.bodySize
                        text: modelData.text
                    }
                }
            }
            Item {
                id: picBox
                visible: reader.pics !== null
                width: parent.width; height: reader.pics ? reader.pics.y + reader.pics.height : 0
            }
        }
    }
}
