import QtQuick

// The thin grey line between two groups of buttons in the bar.
Item {
    property real u: 1
    width: Math.round(24 * u); height: Math.round(Theme.barH * u)
    Rectangle { anchors.centerIn: parent; width: 2; height: Math.round(46 * parent.u); color: Theme.disabled }
}
