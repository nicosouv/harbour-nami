import QtQuick 2.6
import Sailfish.Silica 1.0

// The strip above the keys. The phone names its two corner keys itself, so
// only the centre one is ours to name.
Rectangle {
    property alias text: words.text

    width: parent.width
    height: Math.round(Theme.itemSizeExtraSmall * 0.8)
    color: "black"

    Label {
        id: words
        anchors.centerIn: parent
        font.pixelSize: Theme.fontSizeExtraSmall
        color: "white"
    }
}
