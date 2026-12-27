import QtQuick

// A plain e-ink button, no animation. On the page: white with a black frame and slightly round corners, black when
// `strong` (the main action), `on` (a chosen option) or pressed. In the black bar (`bar`, set by Bar.qml) the other
// way round and square: white words or a white icon on black. Pressed, it always turns the other way round.
Rectangle {
    id: b
    property alias text: label.text
    property string icon: ""   // a path of Icons.js, drawn in place of the words (`text` stays the button's name)
    property bool strong: false
    property bool quiet: false // a side action: smaller words
    property bool on: false    // a chosen option: drawn filled like `strong`
    property bool bar: false   // stands in the black bar
    property bool cell: false  // one of the joined cells of a Choice: square, no margin round its touch area
    property real u: 1
    property string keys: ""
    property bool everywhere: false // its key answers over an open sheet too (Redraw: the screen, not the page)
    property real textSize: Theme.label
    property bool held: false  // pressed, inside a Scroller
    readonly property bool filled: enabled && ((strong || on) !== (area.pressed || held))
    readonly property color ink: !enabled ? Theme.disabled : filled !== bar ? Theme.paper : Theme.ink
    signal clicked

    // Scroller.qml takes the touches over its content and passes the tap and the press on.
    function tap() { if (enabled) clicked() }
    function press(down) { held = down && enabled }

    implicitWidth: icon !== "" ? implicitHeight : Math.round(Math.max(label.implicitWidth + 48 * u, Theme.touch * u))
    implicitHeight: Math.round(Theme.touch * u)
    radius: bar || cell ? 0 : Math.round(Theme.btnRadius * u); antialiasing: radius > 0
    border.width: Theme.frame
    border.color: enabled || bar || cell ? Theme.ink : Theme.disabled
    color: filled !== bar ? Theme.ink : Theme.paper

    Text {
        id: label
        visible: b.icon === ""
        renderType: Text.NativeRendering; antialiasing: Prefs.smooth
        font.hintingPreference: Prefs.smooth ? Font.PreferVerticalHinting : Font.PreferFullHinting
        anchors.centerIn: parent
        width: Math.ceil(Math.min(implicitWidth, b.width - 20 * b.u))
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.family: Theme.sans
        font.pixelSize: Math.round(b.textSize * b.u)
        font.bold: true
        color: b.ink
        textFormat: Text.PlainText // a name from the room is text, never markup
    }
    Loader {
        active: b.icon !== ""
        anchors.centerIn: parent
        width: Math.round(b.height * 0.6); height: width
        sourceComponent: Icon { path: b.icon; colour: b.ink }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: b.bar || b.cell ? 0 : -6 * b.u
        enabled: b.enabled
        onClicked: b.clicked()
    }
    // xochitl takes some keys first (Ctrl+N/O/Q/W/F, Esc, PgUp, PgDn, Del, Home, End, Ctrl+Tab, F1): avoid them.
    // Backspace leaves no page: it deletes a letter where a page takes letters (KeyRow.cover). While a sheet is
    // open only its own buttons answer (Keyboard.qml).
    Shortcut {
        sequence: b.keys
        enabled: b.keys !== "" && b.visible && b.enabled && (b.everywhere || Keyboard.allows(b))
        onActivated: b.clicked()
        onActivatedAmbiguously: b.clicked()
    }
}
