//@ pragma UseQApplication
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
            onPowerClicked: power.toggle()
            onControlClicked: controlCenter.toggle()
        }
    }

    Launcher {}
    Notifications {}
    PowerMenu { id: power }
    Cheatsheet {}
    ControlCenter {
        id: controlCenter
        onSettingsClicked: settings.toggle()
        onPowerClicked: power.toggle()
    }
    SettingsWindow { id: settings }
}
