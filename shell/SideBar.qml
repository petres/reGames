import QtQuick
import "Icons.js" as Icons

// The bar of a page whose board takes the whole height on its side (chess, losing chess, plakoto): a black strip on
// top of the side panel with the buttons of Bar.qml as icons: Back, Rules, Turn, and at the right Redraw and Close.
Rectangle {
    id: sb
    property var app
    implicitHeight: Math.round(Theme.barH * app.u)
    color: Theme.ink
    Row {
        Btn { bar: true; icon: Icons.back; u: sb.app.u; text: "‹ Games"; onClicked: sb.app.back() }
        Btn { bar: true; icon: Icons.rules; u: sb.app.u; text: "Rules"; onClicked: sb.app.showRules(sb.app.gameId) }
        Btn { bar: true; icon: Icons.turn; u: sb.app.u; text: "Turn"; onClicked: sb.app.rotate() }
    }
    Row {
        anchors.right: parent.right
        Btn { bar: true; icon: Icons.redraw; u: sb.app.u; text: "Redraw"; onClicked: sb.app.redraw() }
        Btn { bar: true; icon: Icons.close; u: sb.app.u; text: "Close"; onClicked: sb.app.closeApp() }
    }
}
