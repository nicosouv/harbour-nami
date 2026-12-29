import QtQuick 2.6

Item {
    signal canceled()
    function execute(text, callback, timeout) { callback() }
    function cancel() { canceled() }
}
