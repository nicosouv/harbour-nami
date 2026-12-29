import QtQuick 2.6
import Sailfish.Silica 1.0

// An answer and the digit that gives it
Rectangle {
    id: answer

    property string digit
    property string text
    signal clicked()

    height: Theme.itemSizeExtraSmall
    color: "#FBF4F1"

    Row {
        anchors.centerIn: parent
        spacing: Theme.paddingSmall

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(answer.height * 0.5)
            height: width
            color: "#17131A"

            Label {
                anchors.centerIn: parent
                text: answer.digit
                font.pixelSize: Theme.fontSizeExtraSmall
                color: "#FBF4F1"
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: answer.text
            font.pixelSize: Theme.fontSizeExtraSmall
            font.bold: true
            color: "#17131A"
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: answer.clicked()
    }
}
