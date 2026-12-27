-- Hyprland 0.55 config, ported from my dwm setup (github.com/conni2461/dwm).
-- Session runs under uwsm, so programs are started with `uwsm app --`.
-- Daemons (waybar, hypridle, dunst, cliphist, polkit agent, kanshi) are
-- systemd user services from the NixOS config, not started here.

------------------
---- MONITORS ----
------------------

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- desktop01, preferred mode would give the AOC only 60Hz
hl.monitor({ output = "desc:Ancor Communications Inc ASUS PB277 0x000051C1", mode = "2560x1440@74.92", position = "0x0", scale = 1 })
hl.monitor({ output = "desc:AOC AG273QS8R4 OXVM7JA000030", mode = "2560x1440@240", position = "2560x0", scale = 1 })

-----------------
---- PROGRAMS ----
-----------------

local terminal = "foot"
-- floating terminal, like `st -c floatw` in dwm
local function floatterm(cmd)
    return "foot --app-id=floatw " .. cmd
end

-- dmenu look-alike, colors from dwm's config.h
local menuopts = "-i -f 'monospace 10' -N 1d1f21 -n c5c8c6 -M cc6666 -m 1d1f21 -S cc6666 -s 1d1f21 -H f0c674"

-- ask before running cmd, replaces the rdq script
local function confirm(prompt, cmd)
    -- `test`, not `[`: Hyprland reads a leading [...] as exec rules
    return string.format("test \"$(printf 'No\\nYes' | wmenu %s -p '%s')\" = Yes && %s", menuopts, prompt, cmd)
end

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in     = 2, -- per window side, so 4px between windows
        gaps_out    = 4,
        border_size = 2,
        col = {
            active_border   = "rgb(cc6666)",
            inactive_border = "rgb(1d1f21)",
        },
        layout = "master",
    },

    decoration = {
        rounding = 0,
        shadow   = { enabled = false },
        blur     = { enabled = false },
    },

    animations = { enabled = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        background_color        = 0xff1d1f21,
        vrr                     = 3, -- fullscreen games/videos only
    },
    render = {
        direct_scanout = 2, -- fullscreen games only
    },
})

-- no gaps or border for a lone tiled window (dwm: singlegap = 0, noborder)
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
hl.window_rule({
    name  = "no-border-single",
    match = { float = false, workspace = "w[tv1]" },
    border_size = 0,
})
hl.window_rule({
    name  = "no-border-fullscreen",
    match = { float = false, workspace = "f[1]" },
    border_size = 0,
})

----------------------
---- ANIMATIONS ----
----------------------

hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},   {0.32, 1} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},      {1, 1}    } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},  {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0},   {0.1, 1}  } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 265.2633, dampening = 25.8273644 })

hl.animation({ leaf = "global",        enabled = true, speed = 2.5,  bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 1.2,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 1,    spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 0.9,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 0.5,  bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 0.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 0.4,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 0.8,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 0.9,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 0.9,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 0.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 0.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 0.4,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 0.5,  bezier = "almostLinear", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 1.5,  bezier = "quick" })

----------------
---- LAYOUT ----
----------------

hl.config({
    master = {
        mfact      = 0.55,
        -- attachaside: new windows go to the top of the stack, master stays
        new_status = "slave",
        new_on_top = true,
    },
})

-- gaps_in applies to both neighbours, half of it gives even gaps
local gaps = 4
local function setgaps(d)
    return function()
        gaps = d == 0 and 0 or math.max(0, gaps + d)
        hl.config({ general = { gaps_in = gaps // 2, gaps_out = gaps } })
    end
end

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout    = "de",
        kb_variant   = "nodeadkeys",
        kb_model     = "pc105",
        kb_options   = "caps:escape",
        numlock_by_default = true,
        repeat_delay = 300,
        repeat_rate  = 50, -- autostart.sh ran `xset r rate 300 50`
        follow_mouse = 1,
    },
    -- never move the pointer, like dwm. Focusing flameshot's window on the
    -- leftmost monitor warped it there.
    cursor = { no_warps = true },
})

---------------------
---- KEYBINDINGS ----
---------------------

local mod  = "SUPER"
local dmod = "SUPER + SHIFT"
local function key(mods, k) return mods .. " + " .. k end
local function exec(cmd) return hl.dsp.exec_cmd("uwsm app -- " .. cmd) end
local sh = hl.dsp.exec_cmd -- runs through /bin/sh, for pipelines

hl.bind(key(mod, "D"),      exec("wmenu-run " .. menuopts))
hl.bind(key(mod, "Return"), exec(terminal))
hl.bind(key(mod, "B"),      hl.dsp.exec_cmd("pkill -SIGUSR1 waybar")) -- togglebar

-- stack
hl.bind(key(dmod, "J"),     hl.dsp.layout("rollnext")) -- rotatestack
hl.bind(key(dmod, "K"),     hl.dsp.layout("rollprev"))
hl.bind(key(dmod, "Down"),  hl.dsp.layout("rollnext"))
hl.bind(key(dmod, "Up"),    hl.dsp.layout("rollprev"))
-- dwm focusstack: master layout walks master -> pile top -> down. The
-- generic cycle_next only understands the internal window list, so it
-- visits the stack out of visual order; keep it for floating windows,
-- layoutmsg only handles tiled ones.
local function focusstack(next)
    return function()
        local win = hl.get_active_window()
        if win and win.floating then
            hl.dispatch(hl.dsp.window.cycle_next({ next = next }))
        else
            hl.dispatch(hl.dsp.layout(next and "cyclenext" or "cycleprev"))
        end
    end
end

hl.bind(key(mod, "J"),      focusstack(true))
hl.bind(key(mod, "K"),      focusstack(false))
hl.bind(key(mod, "Down"),   focusstack(true))
hl.bind(key(mod, "Up"),     focusstack(false))
hl.bind(key(mod, "I"),      hl.dsp.layout("addmaster"))
hl.bind(key(mod, "O"),      hl.dsp.layout("removemaster"))
hl.bind(key(mod, "H"),      hl.dsp.layout("mfact -0.05"))
hl.bind(key(mod, "L"),      hl.dsp.layout("mfact +0.05"))
hl.bind(key(mod, "Left"),   hl.dsp.layout("mfact -0.05"))
hl.bind(key(mod, "Right"),  hl.dsp.layout("mfact +0.05"))
hl.bind(key(dmod, "Return"), hl.dsp.layout("swapwithmaster")) -- zoom

-- windows
hl.bind(key(mod, "Tab"),    hl.dsp.focus({ workspace = "previous" }))
hl.bind(key(dmod, "Q"),     hl.dsp.window.close())
hl.bind(key(mod, "F"),      hl.dsp.window.fullscreen())
-- fakefullscreen: the client thinks it is fullscreen, the window stays tiled
hl.bind(key(dmod, "F"),     hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" }))
hl.bind(key(mod, "C"),      hl.dsp.window.center())
hl.bind(key(dmod, "Space"), hl.dsp.window.float({ action = "toggle" }))

-- gaps
hl.bind(key(mod, "minus"), setgaps(-2))
hl.bind(key(mod, "plus"),  setgaps(2))
hl.bind(key(dmod, "plus"), setgaps(0))

-- monitors
hl.bind(key(mod, "comma"),   hl.dsp.focus({ monitor = "-1" }))
hl.bind(key(mod, "period"),  hl.dsp.focus({ monitor = "+1" }))
hl.bind(key(dmod, "comma"),  hl.dsp.window.move({ monitor = "-1" }))
hl.bind(key(dmod, "period"), hl.dsp.window.move({ monitor = "+1" }))

-- tags: 9 per monitor like dwm. Monitor n owns workspaces n*10+1 .. n*10+9,
-- waybar shows them as 1-9. dwm's toggleview/toggletag have no equivalent.
local function tag(m, i)
    return tostring(m.id * 10 + i)
end

-- pin each monitor's tags to it, again when monitors are plugged in or out.
-- Only add a rule when the owner changed, rules can't be removed.
local pinned = {} -- workspace -> monitor name
local function tagrules()
    local active, moved = hl.get_active_monitor(), false
    for _, m in ipairs(hl.get_monitors()) do
        for i = 1, 9 do
            local ws = tag(m, i)
            if pinned[ws] ~= m.name then
                pinned[ws] = m.name
                hl.workspace_rule({ workspace = ws, monitor = m.name, persistent = true, default = i == 1 })
            end
        end
        -- a new monitor already got the first free workspace (e.g. 10) before
        -- this ran, show its tag 1 instead. The stray one closes once empty.
        local id = m.active_workspace and m.active_workspace.id or 0
        if id < m.id * 10 + 1 or id > m.id * 10 + 9 then
            hl.dispatch(hl.dsp.focus({ workspace = tag(m, 1) }))
            moved = true
        end
    end
    if moved and active then
        hl.dispatch(hl.dsp.focus({ monitor = active.name }))
    end
end

-- like dwm's updategeom: windows of an unplugged monitor keep their tag and
-- move to the first monitor. Its tags stop being persistent and close.
local function orphans()
    local first, owned = nil, {}
    for _, m in ipairs(hl.get_monitors()) do
        if not first or m.id < first.id then
            first = m
        end
        owned[m.id] = true
    end
    if not first then
        return
    end
    for _, w in ipairs(hl.get_windows()) do
        local id = w.workspace and w.workspace.id or 0
        if id > 0 and id % 10 > 0 and not owned[id // 10] then
            hl.dispatch(hl.dsp.window.move({ workspace = tag(first, id % 10), follow = false, window = "address:" .. w.address }))
        end
    end
    for ws in pairs(pinned) do
        if not owned[tonumber(ws) // 10] then
            pinned[ws] = nil
            hl.workspace_rule({ workspace = ws, persistent = false })
        end
    end
end

tagrules()
hl.on("monitor.added", tagrules)
hl.on("monitor.removed", function()
    tagrules()
    orphans()
end)
hl.on("config.reloaded", orphans)

for i = 1, 9 do
    hl.bind(key(mod, tostring(i)), function()
        hl.dispatch(hl.dsp.focus({ workspace = tag(hl.get_active_monitor(), i), on_current_monitor = true }))
    end)
    hl.bind(key(dmod, tostring(i)), function()
        hl.dispatch(hl.dsp.window.move({ workspace = tag(hl.get_active_monitor(), i), follow = false }))
    end)
end

-- session
hl.bind(key(dmod, "E"),      sh(confirm("Are you sure you want to exit hyprland?", "uwsm stop")))
hl.bind(key(dmod, "X"),      sh(confirm("Are you sure you want to shutdown?", "shutdown -h now")))
hl.bind(key(dmod, "Y"),      sh(confirm("Are you sure you want to suspend?", "systemctl suspend-then-hibernate")))
hl.bind(key(dmod, "Escape"), sh(confirm("Are you sure you want to reboot?", "reboot")))
hl.bind(key(mod, "Y"),       hl.dsp.exec_cmd("screenlock")) -- slock, from hyprland.nix
hl.bind(key(mod, "R"),       hl.dsp.dpms({ action = "on" })) -- wakedisplays

-- media
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pactl -- set-sink-volume @DEFAULT_SINK@ +5%"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pactl -- set-sink-volume @DEFAULT_SINK@ -5%"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("pactl -- set-sink-mute @DEFAULT_SINK@ toggle"), { locked = true })
for _, k in ipairs({ "XF86AudioPlay", "XF86AudioPause", "XF86AudioStop" }) do
    hl.bind(k, hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
end
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"),     { locked = true })

-- programs
hl.bind(key(mod, "V"),       sh("cliphist list | wmenu -l 20 " .. menuopts .. " | cliphist decode | wl-copy"))
hl.bind(key(mod, "N"),       exec(floatterm("newsboat")))
hl.bind(key(mod, "M"),       exec(floatterm("neomutt")))
hl.bind(key(dmod, "M"),      exec(floatterm("pulsemixer")))
hl.bind(key(mod, "G"),       exec(floatterm("R -q --save")))
hl.bind(key(mod, "Print"),   exec("flameshot gui"))
hl.bind(key(dmod, "acute"),  sh("grep -v '#' ~/bin/shared/unicode | wmenu -l 20 " .. menuopts
    .. " | awk '{print $1}' | tr -d '\\n' | wl-copy && notify-send \"$(wl-paste) copied to clipboard.\""))

-- mouse
hl.bind(key(mod, "mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(key(mod, "mouse:273"), hl.dsp.window.resize(), { mouse = true })
hl.bind(key(mod, "mouse:274"), hl.dsp.window.float({ action = "toggle" }))

-----------------------
---- WINDOW RULES ----
-----------------------

-- floating and centered at 1280x720, like dwm's rules[]
local floating = {
    { class = "^floatw$" },
    { class = "^nwg-look$" },
    { class = "^steam$",   title = "^Steam - News" },
    { class = "^steam$",   title = "^Friends List" },
    { class = "^firefox$", title = "^Library$" },
}
for i, match in ipairs(floating) do
    hl.window_rule({ name = "float-" .. i, match = match, float = true, center = true, size = "1280 720" })
end

-- dialogs float centered at their own size, like dwm does for transient
-- windows. GTK3 (firefox) doesn't mark dialogs modal, so match by title.
local dialogs = {
    { modal = true },
    { class = "^xdg-desktop-portal-gtk$" }, -- portal file chooser
    { title = "^(Open File|Open Files|Open Folder|Save File|Save As|File Upload|Enter name of file to save to)" },
    { class = "^firefox$", title = "^Opening " }, -- "what should firefox do with this file"
}
for i, match in ipairs(dialogs) do
    hl.window_rule({ name = "dialog-" .. i, match = match, float = true, center = true })
end

-- Enable game-only VRR and direct scanout for Proton without per-game rules.
hl.window_rule({
    name = "proton-game-content",
    match = { class = "steam_app.*" },
    content = "game",
})

-- flameshot spans all monitors in one window covering the whole layout. Its
-- fullscreen request is ignored, fullscreen would clamp it to a single
-- monitor. The rule's monitor-local `move` misplaced it, so it is moved to
-- absolute layout coordinates on open. Recomputed when the layout changes,
-- the named rule is updated in place.
local flameshotpos = { x = 0, y = 0 }
local function flameshotrule()
    local x0, y0, x1, y1
    for _, m in ipairs(hl.get_monitors()) do
        x0 = math.min(x0 or m.x, m.x)
        y0 = math.min(y0 or m.y, m.y)
        x1 = math.max(x1 or 0, m.x + math.floor(m.width / m.scale))
        y1 = math.max(y1 or 0, m.y + math.floor(m.height / m.scale))
    end
    flameshotpos = { x = x0 or 0, y = y0 or 0 }
    hl.window_rule({
        name           = "flameshot",
        match          = { title = "^flameshot$" },
        float          = true,
        pin            = true,
        no_anim        = true,
        suppress_event = "fullscreen",
        border_size    = 0,
        rounding       = 0,
        size           = x0 and (x1 - x0) .. " " .. (y1 - y0) or nil,
    })
end
flameshotrule()
hl.on("monitor.added", flameshotrule)
hl.on("monitor.removed", flameshotrule)
hl.on("monitor.layout_changed", flameshotrule) -- kanshi moved monitors
hl.on("window.open", function(w)
    if w and w.title == "flameshot" then
        hl.dispatch(hl.dsp.window.move({ window = w, x = flameshotpos.x, y = flameshotpos.y, relative = false }))
    end
end)

hl.window_rule({ name = "nextcloud", match = { class = "^com.nextcloud.desktopclient.nextcloud$" }, float = true, workspace = "9 silent" })
