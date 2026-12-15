pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lookLua.js" as LookLua

// Saved settings, shared by the control center and the settings window.
// Lives outside the repo so changing settings never dirties git.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/celeste"
    readonly property alias values: adapter

    // Look changes rewrite look.lua and reload Hyprland once the user stops dragging
    function lookChanged() { lookTimer.restart(); }

    function setWallpaper(path) {
        adapter.wallpaper = path;
        Quickshell.execDetached(["hyprctl", "hyprpaper", "wallpaper", "," + path]);
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dir])

    FileView {
        path: root.dir + "/settings.json"
        onAdapterUpdated: writeAdapter()
        onLoaded: if (adapter.wallpaper) wallpaperTimer.start()

        JsonAdapter {
            id: adapter
            property int gapsIn: 3
            property int gapsOut: 5
            property int rounding: 12
            property int borderSize: 2
            property bool blur: true
            property string wallpaper: ""
            property bool dnd: false
            property bool nightLight: false
        }
    }

    FileView {
        id: lookFile
        path: root.dir + "/look.lua"
        blockWrites: true // hyprctl reload must see the new file
    }

    Timer {
        id: lookTimer
        interval: 300
        onTriggered: {
            lookFile.setText(LookLua.toLua(adapter));
            Quickshell.execDetached(["hyprctl", "reload"]);
        }
    }

    // shortcut: assumes hyprpaper is up 2s after login, add a retry if it ever isn't
    Timer {
        id: wallpaperTimer
        interval: 2000
        onTriggered: root.setWallpaper(adapter.wallpaper)
    }

    // Night light runs while this process is alive
    Process {
        running: adapter.nightLight
        command: ["hyprsunset", "-t", "4000"]
    }
}
