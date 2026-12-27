import QtQuick
import QtTest
import "../../../shell"

// The pictures of the Xiangqi rules (RulePics.qml after the text of shell/RulesPage.qml): they stand under the text,
// scrolling brings them into sight, and no caption runs into the drawing below it.
Item {
    id: root
    width: 1620; height: 2160

    QtObject {
        id: fake
        property real u: 1
        property var games: [{ id: "xiangqi", title: "Xiangqi" }]
        function closeRules() { }
        function redraw() { }
    }

    RulesPage { id: rules; app: fake; anchors.fill: parent }

    TestCase {
        name: "RulePics"
        when: windowShown

        // The share of the board colour in the middle of the page, from 0 to 1.
        function boardShare(img) {
            let n = 0, hit = 0
            for (let y = 300; y < 1900; y += 20)
                for (let x = 200; x < 1420; x += 20) {
                    n++
                    if (Qt.colorEqual(img.pixel(x, y), Theme.board)) hit++
                }
            return hit / n
        }

        function find(it, f) {
            if (f(it)) return it
            for (let i = 0; i < it.children.length; i++) { const r = find(it.children[i], f); if (r) return r }
            return null
        }

        function test_pictures() {
            rules.gameId = "xiangqi"
            tryVerify(() => rules.pics !== null, 20000, "no pictures made")
            const pics = rules.pics, sc = find(rules, k => k.objectName === "rulesScroller")
            compare(pics.kinds.length, 7)
            waitForRendering(root)
            verify(pics.mapToItem(rules, 0, 0).y > 600, "the pictures stand under the text")
            for (const c of [...Array(pics.children.length).keys()].map(i => pics.children[i])) if (c.capH !== undefined) {
                const words = c.children[c.children.length - 1]
                verify(words.y + words.height <= c.height, "a caption runs into the next drawing: " + words.text)
            }
            sc.scrollBy(1e6)
            waitForRendering(root)
            const share = boardShare(grabImage(root))
            verify(share > 0.02, "no board in sight at the end: " + share)
            verify(pics.mapToItem(rules, 0, pics.height).y <= rules.height, "the last picture is out of reach")
        }
    }
}
