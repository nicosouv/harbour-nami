.pragma library

// What a key of the Commodore Callback means here. The key under the screen's
// right corner opens the pulley menu without us, the one under the left corner
// comes through src/backkey.h, and 5, 7, 9, 0 and 8 arrive as arrows and
// centre by themselves. That leaves these for answers.
var ANSWERS = "123"

function meaning(key) {
    switch (key) {
    case Qt.Key_Select:
    case Qt.Key_Return:
    case Qt.Key_Enter:
    case Qt.Key_Space:
        return "centre"
    case Qt.Key_Left:
        return "left"
    case Qt.Key_Right:
        return "right"
    case Qt.Key_Up:
        return "up"
    case Qt.Key_Down:
        return "down"
    case Qt.Key_Context1:
    case Qt.Key_Escape:
    case Qt.Key_Backspace:
        return "back"
    }
    for (var i = 0; i < ANSWERS.length; ++i) {
        if (key === ANSWERS.charCodeAt(i)) {
            return ANSWERS.charAt(i)
        }
    }
    return ""
}
