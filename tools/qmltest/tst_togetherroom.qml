import QtQuick
import QtTest
import "../../shell"
import "gameslist.js" as GL

// The Together tab: the lobby card, the Play nearby card and the tiles scroll as one (shell/Scroller.qml).
// - Upright, while both cards rest (the lobby off, without a room or connected with nobody else; play nearby off,
//   no code, nothing typed): at least five rows of tiles show without scrolling.
// - In each state no tile is cut and the tiles start under the cards; the last tile can be scrolled into sight.
// - In every state every text of both cards shows whole, and every button there keeps the touch size; also while
//   the lobby connects or its room does not answer, with the longest label of a room (MaxLabel, 30 runes, wide
//   letters): the head sentence wraps and the card grows (check review X; at 4d952f4d the head kept 3 lines, and
//   on its side "… does not answer." with this label was cut).
// With GAMESPAPER_QMLTEST_SHOTS set, the tab is saved as a picture in each state (together-<side>-<state>.png).
Item {
    id: root
    width: 1620; height: 2160

    readonly property var twoTabletGames: GL.games.filter(g => g.ways.indexOf("tablets") >= 0).map(g => g.id)
    FakeApp {
        id: fake
        games: GL.games
        hall: root.hallIn("off")
        property int togetherCount: 1
        function openSettings() { }
        function connect() { }
        function open(id) { }
        function openWay(id, w) { }
        function openShell(p) { }
        function closeApp() { }
    }
    function hallIn(st, label, text) {
        return { name: "Anna", state: st, label: label || "the game room", text: text || "", asked: null, want: "", asks: [],
            people: [], late: null, near: "", trying: false, games: root.twoTabletGames }
    }

    ListPage { id: page; anchors.fill: parent; app: fake }

    readonly property string showText: "On the other tablet: Together, Play nearby, Type a code. Keep the two tablets close."
    readonly property string longText: "No tablet with a code found. Hold the tablets close, check that the other shows its code and that Bluetooth is on on both."
    // The longest label of a room (link.MaxLabel: 30 runes) in wide letters, and the hall's sentences with it
    // (link/together.go, HallView: "Connecting to <label> …", "<Label> does not answer.").
    readonly property string longLabel: "WMWMWMWMWM WMWMWMWMWM WMWMWMWM"
    // The states: the lobby's state and others, play nearby's view and whether the pad is open.
    // rest: both cards rest.
    readonly property var states: [
        { n: "rest-off", lobby: "off", others: [], near: ["off", "", ""], typing: false, rest: true },
        { n: "rest-alone", lobby: "on", others: [], near: ["off", "", ""], typing: false, rest: true },
        { n: "rest-noroom", lobby: "noroom", others: [], near: ["off", "", ""], typing: false, rest: true },
        { n: "showing", lobby: "on", others: [], near: ["showing", "482913", showText], typing: false, rest: false },
        { n: "typing", lobby: "on", others: [], near: ["off", "", ""], typing: true, rest: false },
        { n: "error", lobby: "off", others: [], near: ["off", "", longText], typing: false, rest: false },
        { n: "connecting", lobby: "connecting", label: longLabel, text: "Connecting to " + longLabel + " …", others: [],
            near: ["off", "", ""], typing: false, rest: false },
        { n: "offline", lobby: "offline", label: longLabel, text: longLabel + " does not answer.", others: [],
            near: ["off", "", ""], typing: false, rest: false },
        { n: "others", lobby: "on", near: ["joined", "", "The other tablet is here."], typing: false, rest: false,
            others: [{ name: "Ben", sign: 1, state: "away", old: "", games: twoTabletGames },
                { name: "Cleo", sign: 2, state: "playing", old: "", games: twoTabletGames }] }
    ]

    TestCase {
        name: "TogetherRoom"
        when: windowShown

        function find(item, pred) {
            if (pred(item)) return item
            for (let i = 0; i < item.children.length; i++) { const r = find(item.children[i], pred); if (r) return r }
            return null
        }
        function all(item, pred, out) {
            if (item.visible === false) return out
            if (pred(item)) out.push(item)
            for (let i = 0; i < item.children.length; i++) all(item.children[i], pred, out)
            return out
        }
        function field() { return find(page, k => k.objectName === "listField") }
        function scroller() { return find(page, k => k.objectName === "listScroller") }
        function lobby() { return find(page, k => k.waiting !== undefined) }
        function near() { return find(page, k => k.typing !== undefined) }
        function lowEdge(k) { return k.mapToItem(page, 0, 0).y + k.height }

        function setState(s) {
            near().typing = false
            fake.others = s.others
            fake.hall = root.hallIn(s.lobby, s.label, s.text)
            fake.nearbyView = { state: s.near[0], code: s.near[1], text: s.near[2], error: s.near[0] === "off" && s.near[2] !== "" }
            near().typing = s.typing
            scroller().toTop()
            waitForRendering(root)
        }

        // Every text of both cards whole, every button of the touch size, no tile cut, the last one in reach.
        function checkLayout(what) {
            const f = field(), l = lobby(), n = near()
            for (const card of [l, n]) {
                for (const t of all(card, k => k.truncated !== undefined && k.text !== undefined, []))
                    verify(!t.truncated, what + ": a text is cut: " + t.text)
                for (const b of all(card, k => k.clicked !== undefined && k.implicitHeight !== undefined, []))
                    verify(b.height >= Math.round(Theme.touch * fake.u), what + ": the button " + b.text + " is " + b.height + " px high")
            }
            verify(f.mapToItem(page, 0, 0).y >= Math.max(lowEdge(l), lowEdge(n)), what + ": the tiles start under the cards")
            const tiles = all(f, k => k.objectName === "tile", [])
            compare(tiles.length, page.shown.length, what + ": every game has its tile")
            for (const t of tiles)
                verify(t.x >= 0 && t.x + t.width <= f.width && t.y >= 0 && t.y + t.height <= f.height, what + ": the tile " + t.y + "+" + t.height + " is cut")
            const sc = scroller()
            const rows = Math.floor((sc.height - f.y + f.gap) / (f.tileH + f.gap))
            sc.scrollBy(1e6)
            verify(lowEdge(tiles[tiles.length - 1]) <= page.height, what + ": the last tile stays under the edge")
            sc.toTop()
            return { rows: rows, lobby: l.height, near: n.height, fieldY: f.y }
        }

        function shot(name) {
            try { grabImage(root).save("/shots/" + name + ".png") } catch (e) { }
        }

        function run(w, h, side) {
            root.width = w; root.height = h; fake.landscape = w > h
            Prefs.listTab = "together"
            tryCompare(page, "tab", "together", 20000)
            const got = {}
            for (const s of root.states) {
                setState(s)
                const r = checkLayout(side + " " + s.n)
                console.log(side + " " + s.n + ": lobby " + r.lobby + " px, nearby " + r.near + " px, tiles from y " + r.fieldY
                    + ", " + r.rows + " rows of " + page.shown.length + " tiles in sight")
                shot("together-" + side + "-" + s.n)
                got[s.n] = r
            }
            setState(root.states[0])
            return got
        }

        function test_upright() {
            const got = run(1620, 2160, "upright")
            for (const s of root.states)
                if (s.rest) verify(got[s.n].rows >= 5, "upright, " + s.n + ": " + got[s.n].rows + " rows of tiles, want 5 or more")
        }

        function test_side() {
            run(2160, 1620, "side")
            root.width = 1620; root.height = 2160; fake.landscape = false
        }
    }
}
