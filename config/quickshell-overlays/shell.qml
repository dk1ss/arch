import QtQuick
import Quickshell
import Quickshell.Io

// All overlays in one Quickshell instance running in the background (autostart in hyprland.lua).
// The shortcuts only send "qs ipc … overlay toggle <name>" → opens instantly instead of
// starting a new program every time. At most one is open; another shortcut switches directly.
// When closed, an overlay is fully unloaded; it starts fresh the next time (empty search etc.).

ShellRoot {
    id: shell
    property string active: ""

    IpcHandler {
        target: "overlay"
        function toggle(name: string): void { shell.active = shell.active === name ? "" : name }
        function open(name: string): void { shell.active = name }
        function close(): void { shell.active = "" }
    }

    LazyLoader { active: shell.active === "wallpaper"; Wallpaper { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "keybinds";  Keybinds  { onCloseRequested: shell.active = "" } }
}
