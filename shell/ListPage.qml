import QtQuick
import "Icons.js" as Icons

// The list of games: tabs, and one tile per game of the open tab, in the order of games.list.
// The bar and the tabs stay; what is below them scrolls in steps (Scroller.qml) when it is taller than the screen.
// Together (docs/play-together.md, S1): the lobby card, then the games both tablets play on two tablets.
// A tile of a game for two tablets carries the two-tablets sign in its corner.
Item {
    id: page
    property var app
    readonly property real u: app.u
    // The kind of each game: its tab and its tile's colour. This is the one place that sorts games into tabs.
    // A game without an entry shows under Board. pentest is a tool: Settings opens it.
    readonly property var kinds: ({ chess: "board", goban: "board", fourrow: "board", dots: "board",
        mill: "board", draughts: "board", reversi: "board", mancala: "board", fiverow: "board",
        backgammon: "board", seabattle: "board", codebreaker: "board",
        foxgeese: "board", konane: "board", honeycomb: "board", tafl: "board", xiangqi: "board",
        losingchess: "board", plakoto: "board",
        patience: "cards", ludo: "dice", yacht: "dice", snakes: "dice", dominoes: "dice", liarsdice: "dice",
        sudoku: "puzzle", nonogram: "puzzle", bridges: "puzzle", fifteen: "puzzle", pairs: "puzzle",
        sudokurace: "puzzle", deephalls: "puzzle", hallstogether: "puzzle",
        mines: "puzzle", pegs: "puzzle", knight: "puzzle", queens: "puzzle",
        pipes: "puzzle", maze: "puzzle", galaxies: "puzzle", dominosa: "puzzle", tents: "puzzle",
        lanterns: "puzzle", plusminus: "puzzle",
        neighbours: "puzzle",
        cages: "puzzle", skyline: "puzzle", greater: "puzzle", shade: "puzzle",
        hedge: "puzzle", beads: "puzzle", railway: "puzzle",
        logicgrid: "puzzle",
        eights: "cards", sixtysix: "cards", rummy: "cards", gofish: "cards", war: "cards", seventeen: "cards", torchdeck: "cards",
        oldmaid: "cards", cribbage: "cards", spite: "cards", hearts: "cards", skat: "cards", doppelkopf: "cards",
        canasta: "cards", mystery: "cards",
        durak: "cards", gin: "cards",
        market: "dice", poker: "cards",
        spider: "cards", freecells: "cards", golf: "cards", pyramid: "cards", yukon: "cards", clock: "cards",
        tenthousand: "dice", pig: "dice", hundred: "dice", ship: "dice", shutbox: "dice",
        words: "words", letters: "words", letterstwo: "words", crosstiles: "words", drawguess: "words", categories: "words",
        wordsteps: "words", folded: "words", dicesheets: "dice", racetrack: "board", sprouts: "board",
        wordchain: "words", ghost: "words", wordsearch: "words", quiz: "words", gamebook: "words",
        conquest: "board", delta: "board", raid: "board", dicecup: "dice",
        starjumps: "board", goose: "dice",
        pentest: "tool" })
    // Older kind names: a kind and its tab. "table" was the tab of table games, later "Cards and dice", now two
    // tabs, Cards and Dice: an old "table" or "cards" opens Cards (tests: listpage_test.go).
    readonly property var alias: ({ table: "cards" })
    // The tabs, left to right. Together is first; it lists games by the lobby, not by kind.
    readonly property var tabs: [
        { id: "together", title: "Together" },
        { id: "board", title: "Board" },
        { id: "cards", title: "Cards" },
        { id: "dice", title: "Dice" },
        { id: "puzzle", title: "Puzzles" },
        { id: "words", title: "Words" }]
    function kindOf(t) { const k = kinds[t.id] || "board"; return alias[k] || k }
    // The tab an old saved tab name opens: "table" the cards tab, "tool" the board tab.
    readonly property string tab: {
        const t = alias[Prefs.listTab] || Prefs.listTab
        return tabs.some(x => x.id === t) ? t : "board"
    }
    onTabChanged: scroller.toTop()
    readonly property var hall: app.hall
    readonly property bool on: hall.state === "on"
    // Games for two tablets: this tablet's; with others here, only those someone else has too (M6).
    readonly property var pairGames: {
        const mine = hall.games || []
        const ps = app.others.filter(p => p.old === "")
        if (!on || ps.length === 0) return mine
        return mine.filter(g => ps.some(p => (p.games || []).indexOf(g) >= 0))
    }
    function twoTablets(t) { return (t.ways || []).indexOf("tablets") >= 0 }
    readonly property var shown: tab === "together" ? app.games.filter(t => pairGames.indexOf(t.id) >= 0)
        : app.games.filter(t => kindOf(t) === tab)
    // A tap: while someone is here to play with, a game for two tablets opens its sheet on "Two tablets" (M8).
    function tapGame(t) {
        if (tab === "together" || (twoTablets(t) && app.partnersFor(t.id).length > 0)) app.openWay(t.id, "tablets")
        else app.open(t.id)
    }

    readonly property int m: Math.round(40 * u)
    Bar {
        id: head
        app: page.app; title: "Games"; home: true; width: parent.width
        Btn { u: page.u; icon: Icons.records; text: "Records"; onClicked: page.app.openShell("records") }
        Btn { u: page.u; icon: Icons.rules; text: "Rules"; onClicked: page.app.openShell("rules") }
        Btn { u: page.u; icon: Icons.settings; text: "Settings"; onClicked: settings.open() }
    }
    // The tabs: the open one is filled. Together shows the number of connected tablets (M7).
    Row {
        id: tabRow
        x: page.m; y: head.height + page.m
        spacing: -Theme.frame // the tabs share their frames: one strip
        readonly property int w: Math.floor((page.width - 2 * page.m - (page.tabs.length - 1) * spacing) / page.tabs.length)
        Repeater {
            model: page.tabs
            TabBtn {
                u: page.u
                width: index < page.tabs.length - 1 ? tabRow.w : page.width - 2 * page.m - (page.tabs.length - 1) * (tabRow.w + tabRow.spacing)
                text: modelData.title; on: page.tab === modelData.id
                count: modelData.id === "together" ? page.app.togetherCount : 0
                onClicked: Prefs.listTab = modelData.id
            }
        }
    }
    // Upright the lobby and play nearby share one frame, a line between them: two frames, their padding and the
    // gap cost a row of tiles.
    readonly property bool oneFrame: !app.landscape
    Scroller {
        id: scroller
        readonly property int top0: page.m // the gap under the tabs scrolls away
        objectName: "listScroller"
        u: page.u
        y: tabRow.y + tabRow.height; width: parent.width; height: parent.height - y
        contentHeight: field.y + field.height + page.m
        Rectangle {
            visible: page.tab === "together" && page.oneFrame
            x: page.m; y: lobbyCard.y; width: page.width - 2 * page.m; height: lobbyCard.height + nearbyCard.height
            radius: Math.round(Theme.radius * page.u); antialiasing: true
            color: Theme.paper; border.width: Theme.frame; border.color: Theme.ink
            Rectangle { y: lobbyCard.height - Math.round(Theme.line / 2); width: parent.width; height: Theme.line; color: Theme.ink }
        }
        LobbyCard {
            id: lobbyCard
            app: page.app
            visible: page.tab === "together"
            framed: !page.oneFrame; padY: page.oneFrame ? Math.round(20 * page.u) : Math.round(36 * page.u)
            x: page.m; y: scroller.top0
            width: page.app.landscape ? Math.round((page.width - 3 * page.m) / 2) : page.width - 2 * page.m
        }
        // Play nearby (docs/nearby.md): two tablets over the radio; under the lobby, beside it on the side.
        NearbyCard {
            id: nearbyCard
            app: page.app
            visible: page.tab === "together"
            framed: !page.oneFrame; padY: page.oneFrame ? Math.round(20 * page.u) : Math.round(36 * page.u)
            x: page.app.landscape ? lobbyCard.x + lobbyCard.width + page.m : page.m
            y: page.app.landscape ? lobbyCard.y : lobbyCard.y + lobbyCard.height
            width: page.app.landscape ? page.width - x - page.m : page.width - 2 * page.m
        }
        // The tiles of the open tab, all of them.
        Item {
            id: field
            objectName: "listField"
            x: page.m; y: nearbyCard.visible ? Math.max(lobbyCard.y + lobbyCard.height, nearbyCard.y + nearbyCard.height) + page.m : scroller.top0
            width: page.width - 2 * page.m
            readonly property int cols: page.app.landscape ? 3 : 2
            readonly property int tileH: Math.round(230 * page.u)
            readonly property int gap: Math.round(28 * page.u)
            readonly property int tileW: Math.floor((width - (cols - 1) * gap) / cols)
            readonly property int rows: Math.ceil(page.shown.length / cols)
            height: Math.max(tileH, rows * (tileH + gap) - gap)

            Label {
                visible: page.shown.length === 0
                width: parent.width; wrapMode: Text.Wrap
                font.pixelSize: Math.round(Theme.body * page.u)
                text: page.tab === "together" ? "No game here plays on both tablets. Update Games on both." : "No games of this kind in this copy of the app."
            }
            Repeater {
                id: tileRep; readonly property var items: page.shown
                model: items.length
                Rectangle {
                    id: tile
                    readonly property var modelData: tileRep.items[index] || ({})
                    objectName: "tile"
                    property bool held: false // pressed (Scroller.qml)
                    function press(down) { held = down }
                    function tap() { page.tapGame(modelData) }
                    readonly property string kind: page.kindOf(modelData)
                    x: (index % field.cols) * (field.tileW + field.gap)
                    y: Math.floor(index / field.cols) * (field.tileH + field.gap)
                    width: field.tileW; height: field.tileH
                    readonly property int bandW: Math.round(34 * page.u)
                    radius: Math.round(Theme.radius * page.u); antialiasing: true
                    color: tile.held ? Theme.pressed : Theme.paper
                    // The kind's colour: a band at the left edge that follows the round corners
                    // (white when colour is off; the tab names the kind). The frame is drawn last, on top of the band.
                    Rectangle {
                        visible: Theme.on && !tile.held
                        width: tile.bandW + tile.radius; height: parent.height
                        radius: tile.radius; antialiasing: true
                        color: Theme.kindFill(tile.kind)
                        Rectangle { x: tile.bandW; width: tile.radius; height: parent.height; color: Theme.paper }
                        Rectangle { x: tile.bandW; width: Theme.line; height: parent.height; color: Theme.ink }
                    }
                    Rectangle {
                        anchors.fill: parent; radius: tile.radius; antialiasing: true
                        color: "transparent"; border.width: Theme.frame; border.color: Theme.ink
                    }
                    // The game's picture (docs/pictures.md), 144 px at its own size. Its drawing starts 12 px inside, so
                    // y 20 puts its top edge level with the title's.
                    GamePic { id: pic; x: tile.bandW + Math.round(18 * page.u); y: Math.round(20 * page.u)
                        size: Math.round(144 * page.u); gameId: modelData.shell || modelData.id; title: modelData.title }
                    // A saved game: a small pill under the picture (the blurb's three lines keep the right side).
                    Rectangle {
                        visible: !!modelData.saved
                        width: Math.round(savedText.implicitWidth + 28 * page.u); height: Math.round(40 * page.u)
                        x: pic.x + Math.floor((pic.width - width) / 2); y: pic.y + pic.height + Math.round(6 * page.u)
                        radius: Math.round(height / 2); antialiasing: true
                        color: tile.held ? Theme.pressed : Theme.paper
                        border.width: Theme.line; border.color: tile.held ? Theme.paper : Theme.ink
                        Label {
                            id: savedText
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(Theme.small * page.u); text: "Saved"
                            color: tile.held ? Theme.paper : Theme.ink
                        }
                    }
                    // The text: the title (beside the two-tablets sign; a long name takes a second line, never cut),
                    // the blurb in the lines left, and at the foot the record line ("Won 2", "Best 41 moves").
                    readonly property string record: (page.app.records.lines || {})[modelData.id] || ""
                    Column {
                        id: words
                        anchors.left: pic.right; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: Math.round(32 * page.u); anchors.leftMargin: Math.round(22 * page.u)
                        spacing: Math.round(8 * page.u)
                        Label {
                            id: name
                            width: parent.width - (page.twoTablets(modelData) ? Math.round(64 * page.u) : 0)
                            wrapMode: Text.Wrap; maximumLineCount: 2; font.bold: true
                            font.pixelSize: Math.round(Theme.big * page.u); text: modelData.title
                            color: tile.held ? Theme.paper : Theme.ink
                        }
                        Label {
                            // What is left under the title, minus the record line: whole lines only.
                            readonly property int lineH: Math.ceil(Theme.small * page.u * 1.2)
                            readonly property int room: tile.height - Math.round(32 * page.u) - name.height - words.spacing
                                - (tile.record !== "" ? lineH + Math.round(20 * page.u) : Math.round(8 * page.u)) // a two-line title with a record line leaves no whole line (open)
                            visible: maximumLineCount > 0
                            width: parent.width; wrapMode: Text.Wrap; maximumLineCount: Math.max(0, Math.min(3, Math.floor(room / lineH)))
                            elide: Text.ElideRight
                            font.pixelSize: Math.round(Theme.small * page.u); text: modelData.blurb
                            color: tile.held ? Theme.paper : Theme.ink
                        }
                    }
                    Label {
                        visible: tile.record !== ""
                        anchors.left: words.left; anchors.right: words.right; anchors.bottom: parent.bottom
                        anchors.bottomMargin: Math.round(16 * page.u)
                        elide: Text.ElideRight; font.bold: true
                        font.pixelSize: Math.round(Theme.small * page.u); text: tile.record
                        color: tile.held ? Theme.paper : Theme.ink
                    }
                    // The two-tablets sign, top right.
                    WaySign {
                        visible: page.twoTablets(modelData)
                        x: parent.width - width - Math.round(20 * page.u); y: Math.round(18 * page.u)
                        width: Math.round(60 * page.u); height: width; kind: "tablets"
                        colour: tile.held ? Theme.paper : Theme.ink
                        fill: tile.held ? Theme.pressed : Theme.paper
                    }
                }
            }
        }
    }
    function openSettings() { settings.open() }
    SettingsSheet { id: settings; app: page.app }
}
