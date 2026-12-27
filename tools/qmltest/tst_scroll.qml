import QtQuick
import QtTest
import "../../shell"
import "gameslist.js" as GL

// The scrolling pages (shell/Scroller.qml): a finger moves the list in steps, never between them; a touch that moves
// opens nothing; a tap opens the tile under it, also after scrolling, and presses a button of the cards; a new tab
// starts at the top. The black bar: its buttons in words and icons, and Close.
Item {
    id: root
    width: 1404; height: 1872 // the reMarkable 2

    FakeApp {
        id: fake
        u: 1404 / 1620
        games: GL.games
        property int togetherCount: 0
        property string opened: ""
        property int closes: 0
        property int connects: 0
        hall: ({ name: "Anna", state: "off", label: "the game room", text: "", asked: null, want: "", asks: [], people: [], late: null,
            games: GL.games.filter(g => g.ways.indexOf("tablets") >= 0).map(g => g.id) })
        function openSettings() { }
        function connect() { connects++ }
        function open(id) { opened = id }
        function openWay(id, w) { opened = id }
        function openShell(p) { opened = "shell:" + p }
        function closeApp() { closes++ }
    }
    ListPage { id: page; anchors.fill: parent; app: fake }

    TestCase {
        name: "Scroll"
        when: windowShown

        function find(it, f) {
            if (f(it)) return it
            for (let i = 0; i < it.children.length; i++) { const r = find(it.children[i], f); if (r) return r }
            return null
        }
        function scroller() { return find(page, k => k.objectName === "listScroller") }
        function tile(id) { return find(page, k => k.objectName === "tile" && k.modelData.id === id) }
        function button(words) { return find(page, k => k.quiet !== undefined && k.text === words && k.visible) }
        function drag(item, x, y0, y1) {
            mousePress(item, x, y0)
            const d = y1 > y0 ? 20 : -20
            for (let y = y0; Math.abs(y1 - y) > 20; y += d) mouseMove(item, x, y)
            mouseMove(item, x, y1)
            mouseRelease(item, x, y1)
        }
        function init() {
            Prefs.listTab = "puzzle"
            tryCompare(page, "tab", "puzzle")
            waitForRendering(root)
            scroller().toTop()
            fake.opened = ""; fake.closes = 0; fake.connects = 0
        }

        function test_aDragScrollsInSteps() {
            const sc = scroller(), seen = []
            const note = () => seen.push(sc.contentY)
            sc.scrolled.connect(note)
            drag(sc, 700, 1300, 700)
            sc.scrolled.disconnect(note)
            verify(sc.contentY >= 600 - 2 * sc.step && sc.contentY <= 600, "follows the finger: " + sc.contentY)
            verify(seen.length <= 6, "in steps, not smoothly: " + seen.length)
            compare(fake.opened, "", "a drag opens no game")
            drag(sc, 700, 300, 1500)
            compare(sc.contentY, 0, "back at the top")
        }
        function test_bTapOpensTheTileUnderIt() {
            const sc = scroller(), last = page.shown[page.shown.length - 1].id, first = page.shown[0].id
            mouseClick(sc, 300, 150)
            compare(fake.opened, first)
            sc.scrollBy(1e6)
            const t = tile(last), p = t.mapToItem(sc, t.width / 2, t.height / 2)
            verify(p.y > 0 && p.y < sc.height, "the last tile is in sight")
            mouseClick(sc, p.x, p.y)
            compare(fake.opened, last)
        }
        function test_cPressShows() {
            const sc = scroller(), t = tile(page.shown[0].id)
            mousePress(sc, 300, 150)
            verify(t.held, "the tile under the finger turns black")
            mouseMove(sc, 300, 220)
            verify(!t.held, "until the finger moves on")
            mouseRelease(sc, 300, 220)
            compare(fake.opened, "")
        }
        function test_dNewTabStartsAtTheTop() {
            scroller().scrollBy(500)
            verify(scroller().contentY > 0)
            Prefs.listTab = "board"
            compare(scroller().contentY, 0)
        }
        function test_eButtonsInTheCards() {
            Prefs.listTab = "together"
            waitForRendering(root)
            const b = button("Connect"), p = b.mapToItem(page, b.width / 2, b.height / 2)
            mouseClick(page, p.x, p.y)
            compare(fake.connects, 1)
        }
        function test_fTheBar() {
            for (const [words, id] of [["Records", "shell:records"], ["Rules", "shell:rules"]]) {
                const b = button(words)
                verify(b.bar && b.icon !== "", words + ": an icon in the bar")
                mouseClick(b)
                compare(fake.opened, id)
            }
            mouseClick(button("Close"))
            compare(fake.closes, 1)
        }
    }
}
