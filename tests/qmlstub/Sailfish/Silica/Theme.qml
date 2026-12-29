pragma Singleton
import QtQuick 2.0

// Every property the key pages use, and
// nothing else: a page reading one Silica lacks must fail here too.
QtObject {
    function rgba(colour, alpha) { return Qt.rgba(0.5, 0.5, 0.5, alpha) }

    readonly property real pixelRatio: 1.5
    readonly property string fontFamily: "Sans"

    readonly property color primaryColor: "#FFFFFF"
    readonly property color secondaryColor: "#B0B0B0"
    readonly property color highlightColor: "#8AC7FF"
    readonly property color secondaryHighlightColor: "#5A93BF"
    readonly property color highlightBackgroundColor: "#3A6A9A"
    readonly property color highlightDimmerColor: "#1A3A5A"
    readonly property color errorColor: "#FF4D4D"
    readonly property real highlightBackgroundOpacity: 0.3
    readonly property real opacityHigh: 0.6
    readonly property real opacityLow: 0.2

    readonly property real fontSizeTiny: 18
    readonly property real fontSizeExtraSmall: 24
    readonly property real fontSizeSmall: 28
    readonly property real fontSizeMedium: 32
    readonly property real fontSizeLarge: 40
    readonly property real fontSizeExtraLarge: 50
    readonly property real fontSizeHuge: 64

    readonly property real paddingSmall: 8
    readonly property real paddingMedium: 16
    readonly property real paddingLarge: 24
    readonly property real horizontalPageMargin: 36

    readonly property real iconSizeExtraSmall: 32
    readonly property real iconSizeSmall: 48
    readonly property real iconSizeMedium: 64
    readonly property real iconSizeLarge: 96
    readonly property real iconSizeExtraLarge: 128
    readonly property real iconSizeLauncher: 86

    readonly property real itemSizeExtraSmall: 64
    readonly property real itemSizeSmall: 100
    readonly property real itemSizeMedium: 130
    readonly property real itemSizeLarge: 160
    readonly property real itemSizeExtraLarge: 200
    readonly property real itemSizeHuge: 256

    readonly property real buttonWidthSmall: 234
    readonly property real buttonWidthMedium: 292
    readonly property real buttonWidthLarge: 444
}
