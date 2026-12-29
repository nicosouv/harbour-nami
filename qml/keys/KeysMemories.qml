import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../js/memories.js" as Memories

// A memory fills the screen. Centre plays it; left and right go to the next
// memory, or to the next photo once it plays.
Item {
    id: memories

    property var list: []
    property int index: 0
    // The clip, once asked for
    property var edit: null
    readonly property var memory: index < list.length ? list[index] : null
    readonly property bool playing: player.playing

    signal said(string text)

    function load() {
        if (!facePipeline || !facePipeline.initialized || edit !== null) return

        var all = facePipeline.getMemories()
        // Today's first, as on the bigger phone
        var hero = Memories.heroIndex(all, new Date())
        if (hero > 0) {
            all.unshift(all.splice(hero, 1)[0])
        }
        list = all
        index = 0
    }

    function stop() {
        player.pause()
        edit = null
    }

    function toggle() {
        if (!memory) return
        if (edit === null) {
            var clip = facePipeline.composeMemoryClip(memory.memory_id, "", width / height)
            if (!clip.shots) {
                said(qsTr("Not enough photos to play"))
                return
            }
            edit = clip
            player.play()
        } else if (player.playing) {
            player.pause()
        } else {
            player.play()
        }
    }

    function step(by) {
        if (edit !== null) {
            var shot = Math.max(0, Math.min(edit.shots.length - 1, player.currentIndex + by))
            player.seek(edit.shots[shot].start_ms)
        } else if (list.length > 0) {
            index = (index + by + list.length) % list.length
        }
    }

    function press(key) {
        if (key === "left" || key === "right") {
            step(key === "left" ? -1 : 1)
        } else if (key === "centre") {
            toggle()
        }
    }

    function dismiss() {
        if (!memory) return
        stop()
        facePipeline.setMemoryDismissed(memory.memory_id, true)
        load()
    }

    MemoryLabels {
        id: labels
    }

    Label {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.horizontalPageMargin
        visible: memories.memory === null
        text: qsTr("Memories appear as your photos add up.")
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.fontSizeLarge
        color: "#FBF4F1"
    }

    Image {
        anchors.fill: parent
        source: memories.memory && memories.memory.cover_photo
                ? "file://" + memories.memory.cover_photo : ""
        sourceSize.width: width
        fillMode: Image.PreserveAspectCrop
        autoTransform: true
        asynchronous: true
        clip: true
    }

    MemoryPlayer {
        id: player
        anchors.fill: parent
        visible: memories.edit !== null
        edit: memories.edit
        onFinished: memories.edit = null
    }

    Rectangle {
        width: Math.min(parent.width, words.width + 2 * Theme.paddingLarge)
        height: words.height + 2 * Theme.paddingLarge
        color: "#FF8A5C"
        visible: memories.memory !== null && !player.playing

        Column {
            id: words
            x: Theme.paddingLarge
            y: Theme.paddingLarge
            width: Math.min(memories.width - 2 * Theme.paddingLarge,
                            Math.max(title.implicitWidth, subtitle.implicitWidth))

            Label {
                id: title
                width: parent.width
                text: labels.title(memories.memory)
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeLarge
                font.bold: true
                color: "#17131A"
            }

            Label {
                id: subtitle
                width: parent.width
                text: labels.subtitle(memories.memory)
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeExtraSmall
                color: "#17131A"
            }
        }
    }

    // How far the clip is
    Rectangle {
        anchors.bottom: parent.bottom
        width: player.durationMs > 0 ? parent.width * player.positionMs / player.durationMs : 0
        height: Theme.paddingSmall
        color: "#FF8A5C"
        visible: memories.edit !== null
    }

    MouseArea {
        anchors.fill: parent
        onClicked: memories.toggle()
    }
}
