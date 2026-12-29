import QtQuick 2.0

// The real one is the window; here an Item holding its children. Pages are
// loaded one by one by the test, so initialPage is only kept, never built.
Item {
    default property alias windowContent: holder.data
    property var initialPage
    property var cover
    property int allowedOrientations
    readonly property int defaultAllowedOrientations: 15
    property QtObject pageStack: null

    function activate() { }

    width: 540
    height: 960

    Item { id: holder }
}
