import QtQuick
Item {
    property bool available: false
    property real percent: 0
    property bool dimmed: false
    property bool warning: false
    property string title
    property string hint
    property string icon
    property string label
    property string popup
    property bool button: false
    property string badge
    property bool wantsKdeItem: false
    property Item kdeItem: null
    function step(delta) {}
    function activate() {}
}
