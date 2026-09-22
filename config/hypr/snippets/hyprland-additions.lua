-- Ausschnitte aus ~/.config/hypr/hyprland.lua, die in dieser Session entstanden sind.
-- Die komplette Datei holt collect.sh von deinem System.

-- Autostart (in hl.on("hyprland.start", ...))
hl.exec_cmd("awww-daemon")
hl.exec_cmd("sleep 1 && bash -c 'awww img \"$(cat ~/.local/state/current-wallpaper 2>/dev/null || echo ~/Pictures/wallpapers/img.jpg)\"'")
hl.exec_cmd("quickshell")
hl.exec_cmd("dunst")

-- Keybinds (Hyprland-Exec kennt ~/.local/bin NICHT im PATH -> volle Pfade)
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("~/.local/bin/toggle-launcher"))
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("~/.local/bin/toggle-theme"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("~/.local/bin/toggle-wallpaper"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("kitty -e yazi"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.local/share/quickshell-lockscreen/lock.sh"))
hl.bind("Print", hl.dsp.exec_cmd("~/.local/bin/screenshot-region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("~/.local/bin/screenshot-full"))

-- Glas-Blur fuer Quickshell-Panels + dunst (Namespaces per `hyprctl layers` ermittelt)
hl.layer_rule({ name = "glass-bar",      match = { namespace = "quickshell" },    blur = true, ignore_alpha = 0.05 })
hl.layer_rule({ name = "glass-launcher", match = { namespace = "launcher" },      blur = true, ignore_alpha = 0.05 })
hl.layer_rule({ name = "glass-theme",    match = { namespace = "theme-picker" },  blur = true, ignore_alpha = 0.05 })
hl.layer_rule({ name = "glass-power",    match = { namespace = "power-menu" },    blur = true, ignore_alpha = 0.05 })
hl.layer_rule({ name = "glass-dunst",    match = { namespace = "notifications" }, blur = true, ignore_alpha = 0.05 })
