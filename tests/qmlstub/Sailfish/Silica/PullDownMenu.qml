import QtQuick 2.0

// Always closed
Item {
    default property alias menuContent: rows.data
    property bool active

    function close() { }

    Column {
        id: rows
        visible: false
    }
}
