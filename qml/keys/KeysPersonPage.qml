import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/faceutils.js" as FaceUtils
import "../js/keys.js" as Keymap

// Every photo of someone, newest first
Page {
    id: page

    property int personId: -1
    property string personName
    property var photos: []

    function refresh() {
        var at = grid.currentIndex
        photos = facePipeline.getPersonPhotos(personId)
        grid.currentIndex = Math.max(0, Math.min(at, photos.length - 1))
    }

    function open() {
        if (photos.length === 0) return
        var viewer = pageStack.push(Qt.resolvedUrl("KeysPhotoPage.qml"), {
            photos: photos, start: grid.currentIndex, personId: personId, personName: personName
        })
        viewer.shown.connect(function (at) { grid.currentIndex = at })
    }

    function press(key, again) {
        if (key === "left") {
            grid.currentIndex = Math.max(0, grid.currentIndex - 1)
        } else if (key === "right") {
            grid.currentIndex = Math.min(photos.length - 1, grid.currentIndex + 1)
        } else if (key === "up") {
            grid.moveCurrentIndexUp()
        } else if (key === "down") {
            grid.moveCurrentIndexDown()
        } else if (key === "centre" && !again) {
            open()
        } else if (key === "back" && !again) {
            goBack()
        }
    }

    function goBack() {
        pageStack.pop()
    }

    allowedOrientations: Orientation.Portrait
    focus: true

    Keys.onPressed: {
        var key = Keymap.meaning(event.key)
        event.accepted = key !== ""
        if (key !== "" && page.status === PageStatus.Active) {
            page.press(key, event.isAutoRepeat)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            forceActiveFocus()
            // A photo may have been taken off this person
            refresh()
        }
    }

    Component.onCompleted: refresh()

    Rectangle {
        anchors.fill: parent
        color: "#17131A"
    }

    Item {
        id: header
        width: parent.width
        height: Theme.itemSizeExtraSmall

        Label {
            anchors {
                left: parent.left
                leftMargin: Theme.paddingLarge
                right: total.left
                rightMargin: Theme.paddingMedium
                verticalCenter: parent.verticalCenter
            }
            text: page.personName
            elide: Text.ElideRight
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            color: "#FBF4F1"
        }

        Label {
            id: total
            anchors {
                right: parent.right
                rightMargin: Theme.paddingLarge
                verticalCenter: parent.verticalCenter
            }
            text: page.photos.length
            font.pixelSize: Theme.fontSizeSmall
            color: "#BBAEB6"
        }
    }

    GridView {
        id: grid
        anchors {
            left: parent.left
            right: parent.right
            top: header.bottom
            bottom: hint.top
        }
        cellWidth: Math.floor(width / 3)
        cellHeight: cellWidth
        clip: true
        highlightFollowsCurrentItem: true
        highlightMoveDuration: 120
        cacheBuffer: height
        model: page.photos

        delegate: Item {
            width: grid.cellWidth
            height: grid.cellHeight

            Image {
                anchors {
                    fill: parent
                    margins: Math.round(Theme.paddingSmall / 4)
                }
                source: FaceUtils.thumbUrl(modelData.file_path)
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectCrop
                clip: true
                asynchronous: true
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: Theme.paddingSmall
                border.color: "#FF8A5C"
                visible: index === grid.currentIndex
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    grid.currentIndex = index
                    page.open()
                }
            }
        }
    }

    KeysHint {
        id: hint
        anchors.bottom: parent.bottom
        text: page.photos.length > 0 ? qsTr("Open") : ""
    }
}
