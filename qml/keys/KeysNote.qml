import QtQuick 2.6
import Sailfish.Silica 1.0

// What a key just did, for a moment
Rectangle {
    id: note

    function show(text) {
        words.text = text
        opacity = 1
        away.restart()
    }

    anchors.centerIn: parent
    width: Math.min(parent.width, words.implicitWidth + 2 * Theme.paddingLarge)
    height: words.implicitHeight + 2 * Theme.paddingMedium
    color: "#17131A"
    opacity: 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: 120 }
    }

    Label {
        id: words
        anchors.centerIn: parent
        font.pixelSize: Theme.fontSizeSmall
        color: "#FBF4F1"
    }

    Timer {
        id: away
        interval: 1500
        onTriggered: note.opacity = 0
    }
}
