import QtQuick 2.0
import Sailfish.Silica 1.0

ApplicationWindow {
    id: root

    // hasKeys: a flip phone, all of it done with the keys
    initialPage: Qt.resolvedUrl(hasKeys ? "keys/KeysHomePage.qml" : "pages/HomePage.qml")
    cover: Qt.resolvedUrl("cover/CoverPage.qml")
    allowedOrientations: defaultAllowedOrientations

    // facePipeline is exposed from C++ via QML context
    // It's automatically available as a global property
    Component.onCompleted: {
        if (facePipeline && facePipeline.initialized) {
            console.log("Face pipeline initialized successfully")
        } else {
            console.warn("Face pipeline not initialized")
        }
    }

    // The flip phone's left key: the page in front goes one step back
    Connections {
        target: backKey
        onAsked: {
            var page = pageStack.currentPage
            if (page && page.goBack) {
                page.goBack()
            } else if (pageStack.depth > 1) {
                pageStack.pop()
            } else {
                backKey.leave()
            }
        }
    }

    Connections {
        target: facePipeline

        onError: {
            console.error("Face pipeline error:", message)
        }

        onScanProgress: {
            console.log("Scan progress:", current, "/", total, "-", currentFile)
        }

        onScanCompleted: {
            console.log("Scan completed:", photosProcessed, "photos,", facesDetected, "faces")
        }
    }
}
