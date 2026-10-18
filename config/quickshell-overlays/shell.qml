import QtQuick
import Quickshell
import Quickshell.Io

// Alle Overlays in einem Quickshell, das im Hintergrund läuft (Autostart in hyprland.lua).
// Die Kürzel schicken nur noch "qs ipc … overlay toggle <name>" → öffnet sofort, statt jedes Mal
// ein neues Programm zu starten. Es ist immer höchstens eines offen; ein anderes Kürzel schaltet direkt um.
// Geschlossen wird ein Overlay ganz entladen, beim nächsten Öffnen startet es frisch (Suche leer usw.).

ShellRoot {
    id: shell
    property string active: ""

    IpcHandler {
        target: "overlay"
        function toggle(name: string): void { shell.active = shell.active === name ? "" : name }
        function open(name: string): void { shell.active = name }
        function close(): void { shell.active = "" }
    }

    LazyLoader { active: shell.active === "launcher";  Launcher  { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "theme";     Theme     { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "wallpaper"; Wallpaper { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "keybinds";  Keybinds  { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "power";     Power     { onCloseRequested: shell.active = "" } }
    LazyLoader { active: shell.active === "overview";  Overview  { onCloseRequested: shell.active = "" } }
}
