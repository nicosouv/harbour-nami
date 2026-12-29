import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/keys.js" as Keymap

// A name: typed, or taken from the people already there. The list follows
// what is typed; down goes into it, up comes back to the name.
Page {
    id: page

    property string title
    property string startName
    // Off when only someone who exists will do
    property bool typing: true
    property int excluded: -1
    property var people: facePipeline.getAllPeople()

    property var matches: []
    // The name being typed is before the first one
    property int row: typing ? -1 : 0
    property bool done: false

    // personId is -1 for someone new
    signal chosen(int personId, string name)

    function filter() {
        var wanted = typing ? field.text.trim().toLowerCase() : ""
        var kept = []
        for (var i = 0; i < people.length; i++) {
            if (people[i].person_id !== excluded
                    && people[i].name.toLowerCase().indexOf(wanted) >= 0) {
                kept.push(people[i])
            }
        }
        matches = kept
        row = Math.min(row, kept.length - 1)
    }

    function accept() {
        if (done) return

        var picked = row >= 0 && row < matches.length ? matches[row] : null
        var text = field.text.trim()
        // The same name twice would be the same person twice
        for (var i = 0; !picked && typing && i < matches.length; i++) {
            if (matches[i].name.toLowerCase() === text.toLowerCase()) {
                picked = matches[i]
            }
        }
        if (!picked && (!typing || text === "")) return

        done = true
        pageStack.pop()
        chosen(picked ? picked.person_id : -1, picked ? picked.name : text)
    }

    function press(key, again) {
        if (key === "down") {
            row = Math.min(matches.length - 1, row + 1)
        } else if (key === "up") {
            row = Math.max(typing ? -1 : 0, row - 1)
        } else if (key === "centre" && !again) {
            accept()
        } else if (key === "back" && !again) {
            goBack()
        }
    }

    function goBack() {
        pageStack.pop()
    }

    allowedOrientations: Orientation.Portrait
    focus: true

    // What the text field has no use for ends up here
    Keys.onPressed: {
        var key = Keymap.meaning(event.key)
        event.accepted = key !== ""
        if (key !== "" && page.status === PageStatus.Active) {
            page.press(key, event.isAutoRepeat)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            if (typing) {
                field.forceActiveFocus()
            } else {
                page.forceActiveFocus()
            }
        }
    }

    Component.onCompleted: filter()

    Rectangle {
        anchors.fill: parent
        color: "#17131A"
    }

    Label {
        id: heading
        x: Theme.paddingLarge
        y: Theme.paddingMedium
        width: parent.width - 2 * x
        text: page.title
        elide: Text.ElideRight
        font.pixelSize: Theme.fontSizeLarge
        font.bold: true
        color: "#FBF4F1"
    }

    TextField {
        id: field
        anchors {
            top: heading.bottom
            topMargin: Theme.paddingMedium
        }
        width: parent.width
        visible: page.typing
        text: page.startName
        label: qsTr("Name")
        placeholderText: qsTr("New name")
        color: "#FBF4F1"
        onTextChanged: page.filter()
    }

    ListView {
        id: list
        anchors {
            left: parent.left
            right: parent.right
            top: page.typing ? field.bottom : heading.bottom
            topMargin: Theme.paddingMedium
            bottom: hint.top
        }
        clip: true
        currentIndex: page.row
        highlightMoveDuration: 120
        model: page.matches

        delegate: Rectangle {
            width: list.width
            height: Theme.itemSizeExtraSmall
            color: index === page.row ? "#FF8A5C" : "transparent"

            Label {
                anchors {
                    left: parent.left
                    right: parent.right
                    margins: Theme.paddingLarge
                    verticalCenter: parent.verticalCenter
                }
                text: modelData.name
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeMedium
                color: index === page.row ? "#17131A" : "#FBF4F1"
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    page.row = index
                    page.accept()
                }
            }
        }
    }

    KeysHint {
        id: hint
        anchors.bottom: parent.bottom
        text: page.row >= 0 || field.text.trim() !== "" ? qsTr("Choose") : ""
    }
}
