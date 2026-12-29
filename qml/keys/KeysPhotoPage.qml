import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../js/keys.js" as Keymap

// One photo, whole. Left and right: the next one.
Page {
    id: page

    property var photos: []
    property int start: 0
    property int personId: -1
    property string personName
    // About to be taken off this person: any key keeps it
    property bool doing: false

    readonly property var photo: list.currentIndex >= 0 && list.currentIndex < photos.length
                                 ? photos[list.currentIndex] : null

    signal shown(int at)

    function press(key, again) {
        if (doing) {
            doing = false
            remorse.cancel()
        } else if (key === "left") {
            list.decrementCurrentIndex()
        } else if (key === "right") {
            list.incrementCurrentIndex()
        } else if (key === "back" && !again) {
            goBack()
        }
    }

    function goBack() {
        if (menu.active) {
            menu.close()
        } else if (doing) {
            doing = false
            remorse.cancel()
        } else {
            page.shown(list.currentIndex)
            pageStack.pop()
        }
    }

    function detach() {
        var photoId = photo.photo_id
        doing = true
        remorse.execute(qsTr("Not %1").arg(personName), function () {
            page.doing = false
            facePipeline.removePersonFromPhoto(page.personId, photoId)
            page.goBack()
        })
    }

    allowedOrientations: Orientation.Portrait
    focus: true

    Keys.onPressed: {
        var key = menu.active ? "" : Keymap.meaning(event.key)
        event.accepted = key !== ""
        if (key !== "" && page.status === PageStatus.Active) {
            page.press(key, event.isAutoRepeat)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            forceActiveFocus()
        }
    }

    // Once the list is laid out: before, its range strictly enforced, it
    // settles on the first photo whatever it is told
    Timer {
        interval: 1
        running: true
        onTriggered: {
            list.currentIndex = page.start
            list.positionViewAtIndex(page.start, ListView.Beginning)
            list.highlightMoveDuration = 150
            list.opacity = 1
        }
    }

    PhotoShareAction {
        id: share
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: height

        PullDownMenu {
            id: menu
            onActiveChanged: {
                if (!active && page.status === PageStatus.Active) {
                    page.forceActiveFocus()
                }
            }

            MenuItem {
                text: qsTr("This is not %1").arg(page.personName)
                visible: page.personId > 0
                onClicked: page.detach()
            }

            MenuItem {
                text: qsTr("Open in Gallery")
                onClicked: Qt.openUrlExternally("file://" + page.photo.file_path)
            }

            MenuItem {
                text: qsTr("Share")
                onClicked: share.sharePhoto(page.photo.file_path)
            }
        }

        ListView {
            id: list
            anchors.fill: parent
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            // Straight to the photo that was opened, then a slide
            highlightMoveDuration: 0
            opacity: 0
            boundsBehavior: Flickable.StopAtBounds
            model: page.photos

            delegate: Image {
                width: list.width
                height: list.height
                source: "file://" + modelData.file_path
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
                autoTransform: true
                asynchronous: true
            }
        }

        Rectangle {
            anchors {
                left: parent.left
                bottom: parent.bottom
                bottomMargin: Theme.itemSizeExtraSmall
            }
            width: day.implicitWidth + 2 * Theme.paddingLarge
            height: day.implicitHeight + Theme.paddingMedium
            color: "#17131A"
            visible: day.text !== ""

            Label {
                id: day
                anchors.centerIn: parent
                text: page.photo && page.photo.timestamp > 0
                      ? new Date(page.photo.timestamp * 1000).toLocaleDateString(labels.locale, "d MMMM yyyy") : ""
                font.pixelSize: Theme.fontSizeSmall
                color: "#FBF4F1"
            }
        }
    }

    MemoryLabels {
        id: labels
    }

    RemorsePopup {
        id: remorse
        onCanceled: page.doing = false
    }
}
