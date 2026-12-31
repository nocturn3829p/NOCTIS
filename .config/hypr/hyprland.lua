local home = os.getenv("HOME")
local cfg = home .. "/.config/"
local root = cfg .. "hypr/"
local n = dofile(cfg .. "noctis/session.lua")
local cli = '"$HOME/.local/bin/noctis" '
hl.monitor({output="",mode="preferred",position="auto",scale="auto"})
if n.screen ~= "" then
    hl.monitor({output=n.screen,mode="preferred",position="auto",scale=n.scale})
end
hl.env("XCURSOR_THEME", n.cursor)
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME","qt6ct")
local path = os.getenv("PATH") or "/usr/bin"
if not (":"..path..":"):find(":"..home.."/.local/bin:",1,true) then
    hl.env("PATH",home.."/.local/bin:"..path)
end
hl.config({
    general={gaps_in=n.gaps,gaps_out=n.gaps*2,border_size=1,layout=n.layout,
        col={active_border=n.accent,inactive_border=n.edge}},
    decoration={rounding=16, inactive_opacity=n.opacity,
        blur={enabled=n.blur>0,size=math.max(1,n.blur),passes=2},
        shadow={enabled=n.shadow,range=16,render_power=3,color=0x36000000}},
    animations={enabled=n.motion},
    misc={disable_hyprland_logo=true,vrr=n.vrr and 2 or 0},
    input={kb_layout=n.keyboard,sensitivity=n.pointer,touchpad={natural_scroll=n.natural}},
    dwindle={preserve_split=true},master={new_status="master"}
})
hl.curve("lunar",{type="bezier",points={{0.2,0.8},{0.2,1}}})
for _,leaf in ipairs({"global","windows","fade","workspaces","layers"}) do
    hl.animation({leaf=leaf,enabled=n.motion,speed=n.duration/100,bezier="lunar"})
end
hl.gesture({fingers=3,direction="horizontal",action="workspace"})
hl.layer_rule({name="noctis",match={namespace="noctis"},blur=n.blur>0,ignore_alpha=0.1})
hl.window_rule({name="pip",match={title="^(Picture-in-Picture|Picture in picture)$"},float=true,pin=true})
hl.window_rule({name="tools",match={class="^(org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor)$"},float=true})
dofile(root.."modules/noctis-keys.lua")(cli,n)
hl.on("hyprland.start",function()
    hl.exec_cmd('mkdir -p "$HOME/.local/state/noctis" && '..cli..'session >>"$HOME/.local/state/noctis/session.log" 2>&1')
end)
hl.on("hyprland.shutdown",function()
    hl.exec_cmd("systemctl --user --no-block stop noctis-shell.service noctis-idle.service noctis-night.service noctis-agent.service noctis-clip.service noctis-inhibit.service")
end)
local custom=cfg.."noctis/custom.lua"
local f=io.open(custom)
if f then f:close() dofile(custom) end
