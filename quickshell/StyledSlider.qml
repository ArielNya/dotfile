import QtQuick

// Emits moved(v) instead of setting value, so the owner stays the source of truth
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0
    signal moved(real value)

    readonly property real ratio: Math.max(0, Math.min(1, (value - from) / (to - from)))

    function emitAt(x) {
        let v = from + Math.max(0, Math.min(1, x / width)) * (to - from);
        if (stepSize > 0) v = Math.round(v / stepSize) * stepSize;
        moved(v);
    }

    implicitHeight: 20

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.overlay

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.cobalt }
                GradientStop { position: 1; color: Theme.magenta }
            }
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: root.ratio * (root.width - width)
        width: 16
        height: 16
        radius: 8
        color: Theme.text
        border.color: Theme.magenta
        border.width: 2
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.emitAt(mouse.x)
        onPositionChanged: mouse => { if (pressed) root.emitAt(mouse.x); }
        onWheel: wheel => {
            const step = root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 20;
            const v = root.value + (wheel.angleDelta.y > 0 ? step : -step);
            root.moved(Math.max(root.from, Math.min(root.to, v)));
        }
    }
}
