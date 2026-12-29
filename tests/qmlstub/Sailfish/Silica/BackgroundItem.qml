import QtQuick 2.0

// A MouseArea in Silica too: pressed, containsMouse and clicked are its own
MouseArea {
    property bool highlighted: pressed
    property bool down: pressed
    width: parent ? parent.width : 0
    height: 100
}
