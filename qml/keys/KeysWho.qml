import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/faceutils.js" as FaceUtils

// One face, one name, three keys.
//
// An answer is written down when the next one is given, or when this goes out
// of sight. Naming a face also names the ones that look like it, which could
// not be taken back cleanly; held for one step, an answer simply never was.
Rectangle {
    id: who

    signal said(string text)
    // Someone has to be picked or typed in
    signal nameWanted()

    property var face: null
    // People it may be, best first, and the one being asked about
    property var guesses: []
    property int choice: 0
    property int remaining: 0
    readonly property var guess: choice < guesses.length ? guesses[choice] : null
    readonly property var known: guess ? facePipeline.getPersonBestFace(guess.person_id) : null

    property var pending: null
    // Faces answered or skipped since the app opened
    property var passed: ({})

    // How many faces to look at for one we can guess: a yes or a no is quicker
    // to give than a name
    readonly property int lookAhead: 12

    function load() {
        if (!facePipeline || !facePipeline.initialized) return

        var all = facePipeline.getUnmappedFaces()
        var waiting = []
        for (var i = 0; i < all.length; i++) {
            if (!passed[all[i].face_id]) {
                waiting.push(all[i])
            }
        }
        remaining = waiting.length

        var found = waiting.length > 0 ? waiting[0] : null
        var names = []
        for (var j = 0; j < waiting.length && j < lookAhead; j++) {
            var some = facePipeline.suggestPeopleForFace(waiting[j].face_id, 3)
            if (some.length > 0) {
                found = waiting[j]
                names = some
                break
            }
        }
        guesses = names
        choice = 0
        face = found
    }

    // Writes the last answer down
    function flush() {
        var last = pending
        pending = null
        if (!last) return

        if (last.kind === "is") {
            facePipeline.identifyFace(last.face.face_id, last.personId, last.name)
        } else if (last.kind === "not") {
            facePipeline.rejectSuggestion(last.face.face_id, last.personId)
        } else if (last.kind === "ignore") {
            facePipeline.ignoreFace(last.face.face_id)
        }
    }

    function answer(kind, personId, name) {
        if (!face) return

        flush()
        pending = {
            kind: kind, personId: personId, name: name,
            face: face, guesses: guesses, choice: choice, remaining: remaining
        }
        if (kind === "not") {
            choice = choice + 1
        } else {
            passed[face.face_id] = true
            load()
        }
    }

    function undo() {
        var last = pending
        if (!last) return false

        pending = null
        delete passed[last.face.face_id]
        guesses = last.guesses
        choice = last.choice
        remaining = last.remaining
        face = last.face
        said(qsTr("Answer taken back"))
        return true
    }

    function name(personId, text) {
        said(text)
        answer("is", personId, text)
    }

    function ignore() {
        said(qsTr("Will not be asked again"))
        answer("ignore", -1, "")
    }

    function press(key) {
        if (!face) return
        if (key === "1") {
            if (guess) {
                name(guess.person_id, guess.name)
            } else {
                nameWanted()
            }
        } else if (key === "2") {
            if (guess) {
                answer("not", guess.person_id, "")
            } else {
                ignore()
            }
        } else if (key === "3") {
            answer("skip", -1, "")
        }
    }

    function crop(entry) {
        return entry && entry.photo_path
            ? FaceUtils.cropUrl(entry.photo_path, entry.bbox_x, entry.bbox_y,
                                entry.bbox_width, entry.bbox_height, false)
            : ""
    }

    color: "#C4206E"

    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.horizontalPageMargin
        spacing: Theme.paddingMedium
        visible: who.face === null

        Label {
            width: parent.width
            text: qsTr("Nobody left to name")
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeExtraLarge
            font.bold: true
            color: "#FBF4F1"
        }

        Label {
            width: parent.width
            text: qsTr("New faces will wait for you here.")
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeSmall
            color: "#FBF4F1"
        }
    }

    Item {
        anchors {
            fill: parent
            margins: Theme.paddingLarge
        }
        visible: who.face !== null

        Label {
            id: count
            anchors {
                right: parent.right
                baseline: question.baseline
            }
            text: who.remaining
            font.pixelSize: Theme.fontSizeSmall
            color: "#FBF4F1"
        }

        Label {
            id: question
            anchors {
                left: parent.left
                right: count.left
                rightMargin: Theme.paddingMedium
            }
            text: who.guess ? qsTr("Is this %1?").arg(who.guess.name) : qsTr("Who is this?")
            elide: Text.ElideRight
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            color: "#FBF4F1"
        }

        Image {
            id: portrait
            anchors {
                left: parent.left
                right: reference.visible ? reference.left : parent.right
                rightMargin: reference.visible ? Theme.paddingMedium : 0
                top: question.bottom
                topMargin: Theme.paddingMedium
                bottom: answers.top
                bottomMargin: Theme.paddingLarge
            }
            source: who.crop(who.face)
            sourceSize.width: 640
            sourceSize.height: 640
            fillMode: Image.PreserveAspectCrop
            clip: true
            asynchronous: true
        }

        // Comparing two faces is easier than remembering one
        Item {
            id: reference
            anchors {
                right: parent.right
                top: portrait.top
            }
            width: Math.round(parent.width * 0.26)
            height: width
            visible: who.guess !== null

            Image {
                id: knownFace
                width: parent.width
                height: width
                source: who.crop(who.known)
                sourceSize.width: 256
                sourceSize.height: 256
                fillMode: Image.PreserveAspectCrop
                clip: true
                asynchronous: true
            }

            Label {
                anchors {
                    top: knownFace.bottom
                    topMargin: Theme.paddingSmall
                }
                width: parent.width
                text: who.guess ? who.guess.name : ""
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeExtraSmall
                color: "#FBF4F1"
            }
        }

        Row {
            id: answers
            anchors.bottom: parent.bottom
            width: parent.width
            spacing: Theme.paddingSmall
            readonly property real share: (width - 2 * spacing) / 3

            KeysAnswer {
                width: answers.share
                digit: "1"
                text: who.guess ? qsTr("Yes") : qsTr("Name")
                onClicked: who.press("1")
            }

            KeysAnswer {
                width: answers.share
                digit: "2"
                text: who.guess ? qsTr("No") : qsTr("Ignore")
                onClicked: who.press("2")
            }

            KeysAnswer {
                width: answers.share
                digit: "3"
                text: qsTr("Skip")
                onClicked: who.press("3")
            }
        }
    }
}
