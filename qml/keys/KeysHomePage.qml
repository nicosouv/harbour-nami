import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/faceutils.js" as FaceUtils
import "../js/keys.js" as Keymap

// Nami on a flip phone: an album of faces, turned with the keys. Up and down
// go from one section to the next, the rest belongs to the section.
Page {
    id: page

    // People, questions, memories
    property int section: 0
    property var people: []
    property int index: 0
    property int photosToScan: 0
    property bool neverScanned: false
    property bool leaving: false
    // A person is about to be deleted: any key keeps them
    property bool doing: false

    readonly property var person: index >= 0 && index < people.length ? people[index] : null
    readonly property bool working: facePipeline && facePipeline.processing
    readonly property bool ready: facePipeline && facePipeline.initialized
    readonly property var sections: [qsTr("People"), qsTr("Who is this?"), qsTr("Memories")]

    // Taken since last time: looked at without asking. More than that is
    // worth a word first, it takes a while.
    readonly property int quietScan: 100

    function folders() {
        var raw = facePipeline.getSetting("scan_folders", "")
        return raw.length > 0
            ? raw.split("\n").filter(function (f) { return f.length > 0 })
            : [facePipeline.getSetting("gallery_path", defaultGalleryPath)]
    }

    function scan() {
        if (ready && !working) {
            facePipeline.scanGalleries(folders(), true)
        }
    }

    function refresh() {
        if (!ready) return

        var shown = person ? person.person_id : -1
        var all = facePipeline.getAllPeople()
        // Whoever was photographed last comes first
        all.sort(function (a, b) {
            return (b.last_photo || 0) - (a.last_photo || 0) || b.photo_count - a.photo_count
        })
        people = all
        index = 0
        for (var i = 0; i < all.length; i++) {
            if (all[i].person_id === shown) {
                index = i
            }
        }
        neverScanned = (facePipeline.getStatistics().total_photos || 0) === 0
    }

    function go(to) {
        if (to === section) return
        who.flush()
        memories.stop()
        section = to
        if (to === 0) {
            refresh()
        } else if (to === 1) {
            who.load()
        } else {
            memories.load()
        }
    }

    function open() {
        if (person) {
            pageStack.push(Qt.resolvedUrl("KeysPersonPage.qml"), {
                personId: person.person_id,
                personName: person.name
            })
        } else if (neverScanned) {
            scan()
        } else {
            go(1)
        }
    }

    function askName() {
        var asked = pageStack.push(Qt.resolvedUrl("KeysNamePage.qml"), {
            title: qsTr("Who is this?")
        })
        asked.chosen.connect(function (personId, name) { who.name(personId, name) })
    }

    function rename() {
        var id = person.person_id
        var asked = pageStack.push(Qt.resolvedUrl("KeysNamePage.qml"), {
            title: qsTr("Rename"), startName: person.name, people: []
        })
        asked.chosen.connect(function (personId, name) {
            facePipeline.updatePersonName(id, name)
            page.refresh()
        })
    }

    function merge() {
        var id = person.person_id
        var asked = pageStack.push(Qt.resolvedUrl("KeysNamePage.qml"), {
            title: qsTr("Same person as"), typing: false, excluded: id
        })
        asked.chosen.connect(function (personId, name) {
            facePipeline.mergePersons(id, personId)
            page.refresh()
        })
    }

    function remove() {
        var id = person.person_id
        doing = true
        remorse.execute(qsTr("Deleting %1").arg(person.name), function () {
            page.doing = false
            facePipeline.deletePerson(id)
            page.refresh()
        })
    }

    function press(key, again) {
        if (doing) {
            doing = false
            remorse.cancel()
        } else if (key === "back") {
            if (!again) {
                goBack()
            }
        } else if (key === "up" || key === "down") {
            if (!again) {
                go((section + (key === "up" ? 2 : 1)) % 3)
            }
        } else if (section === 0) {
            if ((key === "left" || key === "right") && people.length > 0) {
                index = (index + (key === "left" ? people.length - 1 : 1)) % people.length
            } else if (key === "centre" && !again) {
                open()
            }
        } else if (!again) {
            (section === 1 ? who : memories).press(key)
        }
    }

    // The left key, one step at a time
    function goBack() {
        if (menu.active) {
            menu.close()
        } else if (doing) {
            doing = false
            remorse.cancel()
        } else if (section === 1 && who.undo()) {
            return
        } else if (section === 2 && memories.edit !== null) {
            memories.stop()
        } else if (section !== 0) {
            go(0)
        } else if (leaving) {
            backKey.leave()
        } else {
            leaving = true
            staying.restart()
            note.show(qsTr("Once more to quit"))
        }
    }

    allowedOrientations: Orientation.Portrait
    focus: true

    Keys.onPressed: {
        // The menu knows its keys
        var key = menu.active ? "" : Keymap.meaning(event.key)
        event.accepted = key !== ""
        if (key !== "" && page.status === PageStatus.Active) {
            page.press(key, event.isAutoRepeat)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            forceActiveFocus()
            if (section === 0) {
                refresh()
            }
        }
    }

    Component.onCompleted: {
        refresh()
        later.start()
    }

    Component.onDestruction: who.flush()

    Connections {
        target: Qt.application
        onActiveChanged: {
            if (!Qt.application.active) {
                who.flush()
                memories.stop()
            }
        }
    }

    Connections {
        target: facePipeline
        onScanCompleted: {
            page.photosToScan = 0
            facePipeline.generateMemories(true)
            page.refresh()
            // Not under someone's thumb
            if (who.face === null) {
                who.load()
            }
            memories.load()
        }
    }

    // Walks the gallery: after the first picture, never before
    Timer {
        id: later
        interval: 600
        onTriggered: {
            if (!page.ready) return
            facePipeline.generateMemories()
            page.photosToScan = facePipeline.unscannedPhotoCount(page.folders())
            if (!page.neverScanned && page.photosToScan > 0
                    && page.photosToScan <= page.quietScan) {
                page.scan()
            }
        }
    }

    Timer {
        id: staying
        interval: 2000
        onTriggered: page.leaving = false
    }

    Rectangle {
        anchors.fill: parent
        color: "#17131A"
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
                text: qsTr("Settings")
                visible: page.section === 0
                onClicked: pageStack.push(Qt.resolvedUrl("../pages/SettingsPage.qml"))
            }

            MenuItem {
                text: qsTr("Delete this person")
                visible: page.section === 0 && page.person !== null
                onClicked: page.remove()
            }

            MenuItem {
                text: qsTr("Same person as...")
                visible: page.section === 0 && page.people.length > 1
                onClicked: page.merge()
            }

            MenuItem {
                text: qsTr("Rename")
                visible: page.section === 0 && page.person !== null
                onClicked: page.rename()
            }

            MenuItem {
                text: qsTr("Look for new photos")
                visible: page.section === 0 && !page.working
                onClicked: page.scan()
            }

            MenuItem {
                text: qsTr("Never ask about this face")
                visible: page.section === 1 && who.face !== null
                onClicked: who.ignore()
            }

            MenuItem {
                text: qsTr("Pick a name")
                visible: page.section === 1 && who.face !== null
                onClicked: page.askName()
            }

            MenuItem {
                text: qsTr("See the whole photo")
                visible: page.section === 1 && who.face !== null
                onClicked: pageStack.push(Qt.resolvedUrl("KeysPhotoPage.qml"), {
                    photos: [{ file_path: who.face.photo_path }]
                })
            }

            MenuItem {
                text: qsTr("Hide this memory")
                visible: page.section === 2 && memories.memory !== null
                onClicked: memories.dismiss()
            }
        }

        // Where we are, out of the three
        Row {
            id: tabs
            x: Theme.paddingLarge
            height: Math.round(Theme.itemSizeExtraSmall * 0.9)
            spacing: Theme.paddingLarge

            Repeater {
                model: page.sections

                Item {
                    readonly property bool current: index === page.section

                    width: tab.implicitWidth
                    height: tabs.height

                    Label {
                        id: tab
                        anchors.centerIn: parent
                        text: modelData
                        font.pixelSize: Theme.fontSizeExtraSmall
                        font.bold: parent.current
                        color: parent.current ? "#FBF4F1" : "#BBAEB6"
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.round(Theme.paddingSmall * 0.7)
                        color: "#FF8A5C"
                        visible: parent.current
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: page.go(index)
                    }
                }
            }
        }

        Item {
            id: stage
            anchors {
                left: parent.left
                right: parent.right
                top: tabs.bottom
                bottom: hint.top
            }
            clip: true

            Image {
                anchors.fill: parent
                visible: page.section === 0
                source: page.person ? FaceUtils.personAvatarUrl(facePipeline, page.person.person_id, false) : ""
                sourceSize.width: 960
                sourceSize.height: 960
                fillMode: Image.PreserveAspectCrop
                asynchronous: true

                MouseArea {
                    anchors.fill: parent
                    enabled: page.person !== null
                    onClicked: page.open()
                }
            }

            Rectangle {
                anchors {
                    left: parent.left
                    bottom: parent.bottom
                    bottomMargin: Theme.paddingLarge
                }
                width: Math.min(parent.width, Math.max(personName.implicitWidth, personCount.implicitWidth)
                                + 2 * Theme.paddingLarge)
                height: personWords.height + Theme.paddingLarge
                color: "#17131A"
                visible: page.section === 0 && page.person !== null

                Column {
                    id: personWords
                    x: Theme.paddingLarge
                    y: Theme.paddingLarge / 2
                    width: parent.width - 2 * Theme.paddingLarge

                    Label {
                        id: personName
                        width: parent.width
                        text: page.person ? page.person.name : ""
                        elide: Text.ElideRight
                        font.pixelSize: Theme.fontSizeExtraLarge
                        font.bold: true
                        color: "#FBF4F1"
                    }

                    Label {
                        id: personCount
                        text: !page.person ? ""
                              : page.person.photo_count + " " + (page.person.photo_count === 1
                                                                 ? qsTr("photo") : qsTr("photos"))
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: "#BBAEB6"
                    }
                }
            }

            // Nobody yet: what to do about it, and nothing else
            Column {
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingMedium
                visible: page.section === 0 && page.person === null

                Label {
                    width: parent.width
                    text: !page.ready ? qsTr("Nami could not start")
                          : page.neverScanned ? qsTr("Your photos, by who is in them")
                                              : qsTr("Nobody has a name yet")
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.fontSizeExtraLarge
                    font.bold: true
                    color: "#FBF4F1"
                }

                Label {
                    width: parent.width
                    text: page.neverScanned ? qsTr("Nami looks for faces on this phone. Nothing leaves it.")
                                            : qsTr("Nami will ask you who is who.")
                    visible: page.ready
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: "#BBAEB6"
                }
            }

            KeysWho {
                id: who
                anchors.fill: parent
                visible: page.section === 1
                onSaid: note.show(text)
                onNameWanted: page.askName()
            }

            KeysMemories {
                id: memories
                anchors.fill: parent
                visible: page.section === 2
                onSaid: note.show(text)
            }

            // The scan, a line along the top
            Rectangle {
                width: facePipeline && facePipeline.totalPhotos > 0
                       ? parent.width * facePipeline.processedPhotos / facePipeline.totalPhotos : 0
                height: Theme.paddingSmall
                color: "#FF8A5C"
                visible: page.working
            }
        }

        KeysHint {
            id: hint
            anchors.bottom: parent.bottom
            text: {
                if (page.section === 0) {
                    if (page.person) return qsTr("Open")
                    if (page.working) return facePipeline.processedPhotos + " / " + facePipeline.totalPhotos
                    if (!page.ready) return ""
                    if (!page.neverScanned) return qsTr("Start")
                    return page.photosToScan > 0 ? qsTr("Scan %1 photos").arg(page.photosToScan) : qsTr("Scan")
                }
                if (page.section === 1 || memories.memory === null) return ""
                return memories.playing ? qsTr("Pause") : qsTr("Play")
            }
        }
    }

    KeysNote {
        id: note
    }

    RemorsePopup {
        id: remorse
        onCanceled: page.doing = false
    }
}
