-- #######################################################################################
-- HYPRLAND CONFIG (Lua) — migrado desde hyprland.conf (hyprlang) el 2026-10-30
-- Referencia: https://wiki.hypr.land/Configuring/  ·  stubs: /usr/share/hypr/stubs/hl.meta.lua
-- #######################################################################################

local HOME = os.getenv("HOME")

----------------
--- MONITORS ---
----------------
-- Monitor externo por descripción: vale igual por HDMI (NVIDIA, modo Hybrid) o por USB-C (Radeon, modo Integrated)
hl.monitor({ output = "desc:Ancor Communications Inc ASUS MX299 0x00003AC2", mode = "2560x1080@60", position = "0x0", scale = 1 })
hl.monitor({ output = "eDP-1",    mode = "2880x1800@120", position = "2560x0", scale = 1.6 })

-------------------
--- MY PROGRAMS ---
-------------------
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "ags request toggle-launcher > ~/.cache/ags-bind-launcher.log 2>&1"

-----------------
--- AUTOSTART ---
-----------------
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && sleep 1 && systemctl --user restart xdg-desktop-portal xdg-desktop-portal-hyprland")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("ags run")
    hl.exec_cmd("~/.config/hypr/scripts/monitor-manager.sh")
    hl.exec_cmd("~/.local/bin/refresh-rate-power.sh")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("~/.local/bin/ensure-min-brightness.sh 50")       -- brillo mínimo 50% al iniciar sesión
    hl.exec_cmd("easyeffects --service-mode --hide-window")       -- EQ de parlantes (preset Laptop), sin ventana
    -- Al entrar, awww restaura el último fondo (el mismo del login); solo si no hay ninguno, elegir uno
    hl.exec_cmd("sleep 3 && (awww query | grep -q 'image:' || ~/.local/bin/random-wallpaper.sh)")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("~/.local/bin/share-wayland-brosso3d.sh")         -- deja que brosso3d abra apps (VS Code) en esta sesión
end)

-----------------------------
--- ENVIRONMENT VARIABLES ---
-----------------------------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
-- Apps Qt (Dolphin, etc.) siguen el tema GTK (Graphite-Dark oscuro) vía qgtk3
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
-- kitty hace chmod 0700 a su runtime dir; si usa /run/user/1001 borra el ACL de brosso3d (VS Code)
hl.env("KITTY_RUNTIME_DIRECTORY", "/run/user/1001/kitty")
-- Hyprland usa solo la Radeon (/dev/dri/amd-igpu: regla udev 61-amd-igpu.rules). La NVIDIA
-- queda dormida para juegos, y si se cae del bus PCIe (bug #1415) no tumba la sesión.
-- Solo si el enlace existe: si faltara la regla, Hyprland no arrancaría con una ruta inválida.
-- (io.open y no os.execute: Hyprland ignora SIGCHLD y os.execute siempre devuelve nil)
local igpu = io.open("/dev/dri/amd-igpu", "r")
if igpu then
    igpu:close()
    hl.env("AQ_DRM_DEVICES", "/dev/dri/amd-igpu")
    -- Sin esto, libglvnd carga el EGL de NVIDIA al enumerar dispositivos y Hyprland deja
    -- /dev/nvidia0 abierto (la GPU no se duerme). Las apps heredan el EGL solo-Mesa;
    -- los juegos Vulkan/DXVK no usan EGL, y prime-run vuelve a poner el de NVIDIA.
    hl.env("__EGL_VENDOR_LIBRARY_FILENAMES", "/usr/share/glvnd/egl_vendor.d/50_mesa.json")
end

---------------------
--- LOOK AND FEEL ---
---------------------
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 20,
        border_size = 2,
        -- Fallback de primer arranque; lo sobreescribe ~/.cache/wal/colors-hyprland.lua (al final)
        col = {
            active_border   = { colors = { "rgba(89b4faff)", "rgba(cba6f7ff)", "rgba(89dcebff)" }, angle = 45 },
            inactive_border = "rgba(45475aaa)",
        },
        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 14,
        rounding_power   = 2,
        active_opacity   = 0.95,
        inactive_opacity = 0.82,
        dim_inactive     = true,
        dim_strength     = 0.15,
        shadow = {
            enabled        = true,
            range          = 20,
            render_power   = 4,
            color          = "rgba(0d0d1aee)",
            color_inactive = "rgba(0d0d1a77)",
            offset         = "0 4",
        },
        -- Blur aligerado: 3 passes/size 8 rinde ~igual que 4/14 con mucho menos GPU (mejor batería en la laptop)
        blur = {
            enabled           = true,
            size              = 8,
            passes            = 3,
            vibrancy          = 0.35,
            vibrancy_darkness = 0.5,
            noise             = 0.02,
            contrast          = 0.9,
            brightness        = 0.85,
            xray              = false,
            new_optimizations = true,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        -- Sin fondo/logo por defecto: evita el destello entre el login y el escritorio
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = 0x111111,
        -- No recargar la config sola al cambiar un archivo (p.ej. los colores de pywal,
        -- reescritos cada hora). Ese reload reseteaba el estado de runtime (monitor
        -- externo-solo, super-drag off, etc.). Los bordes pywal se aplican en vivo con
        -- `hyprctl eval` desde random-wallpaper.sh. Tras editar a mano: hyprctl reload
        disable_autoreload = true,
        -- Ahorro de energía y fluidez para juegos
        vrr = 1,
    },

    render = {
        -- Optimización para apps y juegos en pantalla completa (direct scanout)
        direct_scanout = false,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Curvas
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},     {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05},  {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},        {1, 1}       } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},     {0.1, 1}     } })
-- Rebotes: overshot (ventanas), elastic_bounce (workspaces), wobbly (mover/redimensionar)
hl.curve("overshot",       { type = "bezier", points = { {0.13, 0.99},  {0.29, 1.1}  } })
hl.curve("elastic_bounce", { type = "bezier", points = { {0.175, 0.885}, {0.32, 1.15} } })
hl.curve("wobbly",         { type = "bezier", points = { {0.34, 1.56},  {0.64, 1}    } })

local function anim(leaf, speed, bezier, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = bezier, style = style })
end

anim("global", 10, "default")
anim("border", 5.39, "easeOutQuint")

-- Ventanas — entran con pop marcado y rebote, se mueven con rebote, salen encogiéndose
anim("windows",     5,   "overshot")
anim("windowsIn",   5.5, "overshot",       "popin 60%")
anim("windowsOut",  2.5, "easeInOutCubic", "popin 70%")
anim("windowsMove", 5,   "wobbly")

-- Fades
anim("fadeIn",  3,    "easeOutQuint")
anim("fadeOut", 2,    "quick")
anim("fade",    3.03, "quick")
anim("fadeDim", 4,    "easeOutQuint")

-- Layers (barra, menús, notificaciones) — popin con rebote
anim("layers",        4,   "overshot")
anim("layersIn",      4.5, "overshot",     "popin 80%")
anim("layersOut",     2,   "quick",        "fade")
anim("fadeLayersIn",  2.5, "easeOutQuint")
anim("fadeLayersOut", 1.5, "quick")

-- Workspaces — Rebote Fluido, deslizamiento más amplio
anim("workspaces", 6, "elastic_bounce", "slidefade 25%")

-- Scratchpad / special workspace — entra desde abajo con rebote
anim("specialWorkspace", 5, "overshot", "slidefadevert 30%")

-------------
--- INPUT ---
-------------
hl.device({
    name          = "logitech-g502-1",
    accel_profile = "flat",
    sensitivity   = -0.25,
})

-------------------
--- KEYBINDINGS ---
-------------------
local mainMod = "SUPER"
local function bind(keys, dsp, opts) hl.bind(keys, dsp, opts) end
local function exec(cmd) return hl.dsp.exec_cmd(cmd) end
local LOCKED        = { locked = true }
local LOCKED_REPEAT = { locked = true, repeating = true }

bind(mainMod .. " + Q", exec(terminal))
bind(mainMod .. " + L", exec("loginctl lock-session"))  -- Bloquear pantalla (hyprlock)
bind(mainMod .. " + T", exec("kitty --class kitty-float"))
bind(mainMod .. " + C", hl.dsp.window.close())
bind(mainMod .. " + SHIFT + M", hl.dsp.exit())
bind(mainMod .. " + E", exec(fileManager))
bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
bind(mainMod .. " + SHIFT + V", exec("cliphist list | wofi --dmenu | cliphist decode | wl-copy"))
bind(mainMod .. " + R", exec(menu))
bind(mainMod .. " + P", hl.dsp.window.pseudo())
bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
bind(mainMod .. " + A", exec("~/.local/bin/refresh-bar.sh"))
bind("ALT + left",  hl.dsp.focus({ workspace = "-1" }))
bind("ALT + right", hl.dsp.focus({ workspace = "+1" }))
bind("ALT + TAB",   hl.dsp.focus({ workspace = "previous" }))

bind("SUPER + F12",         exec("~/.local/bin/kvm-fix.sh"))
bind("SUPER + SHIFT + W",   exec("~/.local/bin/live-wallpaper.sh"))
bind("SUPER + W",           exec("~/.local/bin/random-wallpaper.sh --force"))
bind("SUPER + O",           exec("ags request toggle-control-center"))
bind("SUPER + N",           exec("ags request toggle-notif > ~/.cache/ags-bind-notif.log 2>&1"))
bind("SUPER + SHIFT + E",   exec("ags request toggle-power > ~/.cache/ags-bind-power.log 2>&1"))
bind("SUPER + B",           exec("pkill ags || ags run"))
-- Alterna GPU Integrated (diario, NVIDIA apagada) / Hybrid (juegos); aplica al cerrar sesión
bind("SUPER + SHIFT + G",   exec("~/.local/bin/gpu-mode.sh toggle"))
-- HoN: si la ventana de juvio.exe se va diminuta (119x34), reescalar a 2560x1080 en vivo
bind("SUPER + SHIFT + H", function()
    hl.dispatch(hl.dsp.window.resize({ window = "class:juvio.exe", x = 2560, y = 1080 }))
    hl.dispatch(hl.dsp.window.move({ window = "class:juvio.exe", x = 0, y = 0 }))
end)

-- Focus movement
bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Workspaces 1-10 (tecla 0 = workspace 10)
for i = 1, 10 do
    local key = i % 10
    bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = true }))
end

-- Scratchpad
bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))

-- Screenshot (selección de área)
bind(mainMod .. " + SHIFT + S", exec([[grim -g "$(slurp)" - | tee ~/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png | wl-copy]]))

-- Grabar pantalla completa (video + audio)
bind(mainMod .. " + ALT + R",         exec("~/.local/bin/screen-recorder.sh toggle"))
-- Grabar un área específica (video + audio)
bind(mainMod .. " + ALT + SHIFT + R", exec("~/.local/bin/screen-recorder.sh toggle-region"))
-- Pausar/Reanudar grabación
bind(mainMod .. " + ALT + P",         exec("~/.local/bin/screen-recorder.sh pause"))

-- Scroll workspaces
bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

-- Move/resize windows (toggle-super-drag.sh quita/pone el de mouse:272 en vivo)
bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia
bind("XF86AudioRaiseVolume",  exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), LOCKED_REPEAT)
bind("XF86AudioLowerVolume",  exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      LOCKED_REPEAT)
bind("XF86AudioMute",         exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     LOCKED_REPEAT)
bind("XF86AudioMicMute",      exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   LOCKED_REPEAT)
bind("XF86MonBrightnessUp",   exec([[brightnessctl -d 'amdgpu_bl*' -e4 -n2 set 5%+ && ags request "osd-brightness"]]), LOCKED_REPEAT)
bind("XF86MonBrightnessDown", exec([[brightnessctl -d 'amdgpu_bl*' -e4 -n2 set 5%- && ags request "osd-brightness"]]), LOCKED_REPEAT)

-- Playerctl
bind("XF86AudioNext",  exec("playerctl next"),       LOCKED)
bind("XF86AudioPause", exec("playerctl play-pause"), LOCKED)
bind("XF86AudioPlay",  exec("playerctl play-pause"), LOCKED)
bind("XF86AudioPrev",  exec("playerctl previous"),   LOCKED)

-- ASUS G14: Fn+F2/F3 (teclado) y Fn+F5 (perfil) los maneja asusd; aquí solo el aviso
bind("XF86Launch4", exec([[sleep 0.3 && notify-send -t 1500 -h string:x-canonical-private-synchronous:asus-profile "Perfil de energía" "$(asusctl profile get 2>/dev/null | sed -n 's/^Active profile: //p')"]]), LOCKED)
-- Tecla ROG/Copilot (envía Super+Shift+F23) -> ROG Control Center
bind("SUPER + SHIFT + code:201", exec("rog-control-center"))

-- Tapa de la laptop
bind("switch:on:Lid Switch",  exec("~/.config/hypr/scripts/toggle-internal-monitor.sh --disable"), LOCKED)
bind("switch:off:Lid Switch", exec("~/.config/hypr/scripts/toggle-internal-monitor.sh --enable"),  LOCKED)

------------------------------
--- WINDOWS AND WORKSPACES ---
------------------------------

-- Ignora el "maximize" que piden apps como kitty (Wayland) al abrir; si no, nacen
-- en fullscreen 1 en vez de stackearse en el layout. Maximizar a mano: SUPER+M
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Heroes of Newerth (Juvio): forzar fullscreen sin borde
hl.window_rule({
    name  = "hon-fullscreen",
    match = { class = [[^([jJ][uU][vV][iI][oO](\.[eE][xX][eE])?|[hH][oO][nN](\.[eE][xX][eE])?)$]] },
    float = true, fullscreen = true, border_size = 0,
})

-- Battle.net games
hl.window_rule({
    name  = "battlenet-games",
    match = { class = [[^.*([hH]eroes|[sS]tar[cC]raft|[wW]arcraft|[wW]ow|[dD]iablo|[oO]verwatch|[hH]earthstone).*$]] },
    float = true, fullscreen = true, border_size = 0,
})

-- Battle.net Launcher
hl.window_rule({ name = "battlenet-launcher", match = { class = [[^([bB]attle\.net.*)$]] }, float = true })

-- Google Chrome Picture-in-Picture
hl.window_rule({
    name  = "pip",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    size  = { "monitor_w*0.2", "monitor_h*0.2" },
    move  = { "monitor_w*0.79", "monitor_h*0.79" },
})

-- Layer rules para blur
for _, ns in ipairs({ "bar", "dashboard", "wofi" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^(" .. ns .. ")$" }, blur = true, ignore_alpha = 0.1 })
end

-- Gestos (swipe de workspaces tipo Mac)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- 3 dedos vertical (aplicaciones y sistema)
hl.gesture({ fingers = 3, direction = "up",   action = function() hl.dispatch(exec("ags request toggle-launcher")) end })
hl.gesture({ fingers = 3, direction = "down", action = function() hl.dispatch(exec("ags request toggle-control-center")) end })

-- 4 dedos vertical (manejo de ventanas)
hl.gesture({ fingers = 4, direction = "up",   action = function() hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" })) end })
hl.gesture({ fingers = 4, direction = "down", action = function() hl.dispatch(hl.dsp.window.close()) end })

------------------------------
--- PYWAL COLORS (al final, sobreescribe los bordes fallback)
------------------------------
-- Lo genera ~/.local/bin/random-wallpaper.sh; si aún no existe, quedan los colores de arriba
local walColors = HOME .. "/.cache/wal/colors-hyprland.lua"
local f = io.open(walColors, "r")
if f then
    f:close()
    require((walColors:gsub("%.lua$", "")))
end
