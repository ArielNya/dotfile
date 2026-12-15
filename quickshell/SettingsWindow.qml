import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    property string tab: "look"
    readonly property string wallpaperDir: Quickshell.env("HOME") + "/.config/wallpapers"
    readonly property string currentWallpaper: Settings.values.wallpaper || wallpaperDir + "/celeste.jpg"

    readonly property var tabs: [
        { id: "look", icon: "󰏘", label: "Look" },
        { id: "wallpaper", icon: "󰸉", label: "Wallpaper" },
    ]

    function toggle() {
        visible = !visible;
        if (visible) keys.forceActiveFocus();
    }

    visible: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.dim
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-settings"

    IpcHandler {
        target: "settings"
        function toggle(): void { root.toggle(); }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.visible = false
    }

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }

    component SettingSlider: Column {
        id: setting
        property string label
        property int value
        property int to
        signal moved(int value)

        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 18

            Text {
                text: setting.label
                color: Theme.text
                font { family: Theme.font; pixelSize: 13 }
            }

            Text {
                anchors.right: parent.right
                text: setting.value + " px"
                color: Theme.electric
                font { family: Theme.font; pixelSize: 13; bold: true }
            }
        }

        StyledSlider {
            width: parent.width
            value: setting.value
            to: setting.to
            stepSize: 1
            onMoved: v => setting.moved(Math.round(v))
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 720
        height: 480
        radius: Theme.radius
        color: Theme.base
        border.color: Theme.cobalt
        border.width: 2

        MouseArea { anchors.fill: parent } // swallow clicks inside the window

        // Sidebar
        Rectangle {
            id: sidebar
            width: 180
            height: parent.height
            radius: Theme.radius
            color: Theme.surface

            Column {
                x: 12
                y: 18
                width: parent.width - 24
                spacing: 6

                Text {
                    leftPadding: 8
                    bottomPadding: 12
                    text: "Settings"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 18; bold: true }
                }

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tabButton
                        required property var modelData
                        readonly property bool current: root.tab === modelData.id

                        width: parent.width
                        height: 38
                        radius: 10
                        color: current ? Theme.overlay : tabArea.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"

                        Rectangle {
                            visible: tabButton.current
                            width: 3
                            height: 20
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.magenta
                        }

                        Row {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10

                            Text {
                                text: tabButton.modelData.icon
                                color: tabButton.current ? Theme.magenta : Theme.violet
                                font { family: Theme.font; pixelSize: 16 }
                            }

                            Text {
                                text: tabButton.modelData.label
                                color: tabButton.current ? Theme.text : Theme.muted
                                font { family: Theme.font; pixelSize: 13; bold: tabButton.current }
                            }
                        }

                        MouseArea {
                            id: tabArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = tabButton.modelData.id
                        }
                    }
                }
            }

            Text {
                anchors { bottom: parent.bottom; left: parent.left; margins: 20 }
                text: "Esc to close"
                color: Theme.muted
                font { family: Theme.font; pixelSize: 11 }
            }
        }

        Item {
            anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 24 }

            // Look: changes apply to Hyprland a moment after you stop dragging
            Column {
                visible: root.tab === "look"
                width: parent.width
                spacing: 22

                SettingSlider {
                    label: "Gaps between windows"
                    value: Settings.values.gapsIn
                    to: 20
                    onMoved: v => { Settings.values.gapsIn = v; Settings.lookChanged(); }
                }

                SettingSlider {
                    label: "Gaps at screen edges"
                    value: Settings.values.gapsOut
                    to: 30
                    onMoved: v => { Settings.values.gapsOut = v; Settings.lookChanged(); }
                }

                SettingSlider {
                    label: "Corner rounding"
                    value: Settings.values.rounding
                    to: 20
                    onMoved: v => { Settings.values.rounding = v; Settings.lookChanged(); }
                }

                SettingSlider {
                    label: "Border size"
                    value: Settings.values.borderSize
                    to: 5
                    onMoved: v => { Settings.values.borderSize = v; Settings.lookChanged(); }
                }

                Item {
                    width: parent.width
                    height: 24

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Blur behind transparent windows"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 13 }
                    }

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: Settings.values.blur
                        onToggled: { Settings.values.blur = !Settings.values.blur; Settings.lookChanged(); }
                    }
                }
            }

            // Wallpaper: every image in ~/.config/wallpapers
            Item {
                visible: root.tab === "wallpaper"
                anchors.fill: parent

                Text {
                    id: wallpaperHint
                    width: parent.width
                    text: "Click one to apply it. Drop images into ~/.config/wallpapers to add more."
                    color: Theme.muted
                    wrapMode: Text.Wrap
                    font { family: Theme.font; pixelSize: 12 }
                }

                GridView {
                    anchors { top: wallpaperHint.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom }
                    clip: true
                    cellWidth: width / 3
                    cellHeight: cellWidth * 0.62

                    model: FolderListModel {
                        folder: "file://" + root.wallpaperDir
                        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
                        showDirs: false
                    }

                    delegate: Item {
                        id: thumb
                        required property string filePath
                        required property url fileUrl
                        readonly property bool current: filePath === root.currentWallpaper

                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 10
                            color: Theme.surface
                            border.color: thumb.current ? Theme.magenta : thumbArea.containsMouse ? Theme.cobalt : Theme.overlay
                            border.width: thumb.current ? 3 : 2
                            clip: true

                            Image {
                                anchors.fill: parent
                                anchors.margins: parent.border.width
                                source: thumb.fileUrl
                                sourceSize.width: 320
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        MouseArea {
                            id: thumbArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Settings.setWallpaper(thumb.filePath)
                        }
                    }
                }
            }
        }
    }
}
