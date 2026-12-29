import QtQuick 2.0

Item {
    property int status: 2          // PageStatus.Active
    property int allowedOrientations
    property bool backNavigation: true
    property bool forwardNavigation: true

    width: 540
    height: 960
}
