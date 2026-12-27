import QtQuick

// A list or text taller than the screen (remarkKit's Scroller): the finger moves it in steps, each step one
// update of the screen; nothing glides and nothing runs on by itself. It takes the touches over its content: a tap
// goes to the deepest item under the finger with a tap() function (Btn, the list's tiles), whose press(true) shows
// it pressed until the finger lifts or moves on. The content goes inside; `contentHeight` says how tall it is.
// A thin bar at the right edge shows where the view is when there is more than fits.
// For the app's own pages only: a game's page fits the screen and never scrolls (docs/development.md).
Item {
    id: sc
    default property alias content: flick.flickableData
    property alias contentHeight: flick.contentHeight
    readonly property alias contentY: flick.contentY
    readonly property alias contentItem: flick.contentItem
    property real u: 1
    readonly property int step: Math.round(Theme.scrollStep * u)
    readonly property int slop: Math.round(Theme.tapSlop * u)
    signal scrolled
    clip: true

    // One view further down (1) or up (-1), less one step, so the last lines stay in sight: the keyboard cover.
    function page(dir) {
        scrollBy(dir * Math.max(step, height - step))
    }
    // Back to the top (`scrolled`, if it moved).
    function toTop() {
        scrollBy(-flick.contentY)
    }
    // dy px further down (or up, if negative), as far as it goes.
    function scrollBy(dy) {
        const max = Math.max(0, flick.contentHeight - flick.height)
        const y = Math.max(0, Math.min(max, flick.contentY + Math.round(dy)))
        if (y === flick.contentY)
            return
        flick.contentY = y
        scrolled()
    }
    // A tap at x, y (in this item).
    function tap(x, y) {
        const best = itemAt(x, y)
        if (best)
            best.tap()
    }
    // The item a tap at x, y (in this item) goes to: the deepest one there with a tap(), or null.
    function itemAt(x, y) {
        let item = flick.contentItem, best = null
        let p = item.mapFromItem(sc, x, y)
        while (true) {
            const c = item.childAt(p.x, p.y)
            if (!c)
                break
            p = c.mapFromItem(item, p.x, p.y)
            item = c
            if (typeof c.tap === "function" && c.enabled)
                best = c
        }
        return best
    }
    onHeightChanged: scrollBy(0)

    Flickable {
        id: flick
        anchors.fill: parent
        interactive: false
        contentWidth: width
        onContentHeightChanged: sc.scrollBy(0)
    }

    MultiPointTouchArea {
        anchors.fill: parent
        mouseEnabled: true
        maximumTouchPoints: 1                   // (a palm beside the finger made the list jump)
        property double pressTime: 0
        property bool swiped: false
        property real scrolledTo: 0
        property var held: null                 // the item shown pressed (press(true)), or null
        function hold(item) {
            if (held === item)
                return
            if (held && typeof held.press === "function")
                held.press(false)
            held = item && typeof item.press === "function" ? item : null
            if (held)
                held.press(true)
        }
        onPressed: (touchPoints) => {
            pressTime = Date.now()
            swiped = false
            if (touchPoints.length > 0)
                hold(sc.itemAt(touchPoints[0].x, touchPoints[0].y))
        }
        onCanceled: hold(null)
        onUpdated: (touchPoints) => {
            if (touchPoints.length === 0)
                return
            const t = touchPoints[0]
            if (held && (Math.abs(t.x - t.startX) >= sc.slop || Math.abs(t.y - t.startY) >= sc.slop))
                hold(null)
            if (!swiped) {
                const dx = t.x - t.startX, dy = t.y - t.startY
                if (Date.now() - pressTime > 1000 || Math.abs(dy) < sc.step || Math.abs(dy) < 2 * Math.abs(dx))
                    return
                swiped = true
                scrolledTo = t.startY
            }
            if (Math.abs(t.y - scrolledTo) >= sc.step) {
                sc.scrollBy(scrolledTo - t.y)
                scrolledTo = t.y
            }
        }
        onReleased: (touchPoints) => {
            hold(null)
            if (touchPoints.length === 0)
                return
            const t = touchPoints[0]
            if (!swiped && Math.abs(t.x - t.startX) < sc.slop && Math.abs(t.y - t.startY) < sc.slop)
                sc.tap(t.x, t.y)
        }
    }

    // Where the view is.
    Rectangle {
        objectName: "scrollBar"
        visible: flick.contentHeight > flick.height + 1
        anchors.right: parent.right
        width: Math.round(8 * sc.u)
        y: Math.round(flick.contentY / flick.contentHeight * sc.height)
        height: Math.max(Math.round(46 * sc.u), Math.round(flick.height / Math.max(1, flick.contentHeight) * sc.height))
        color: Theme.ink
    }
}
