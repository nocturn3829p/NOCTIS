return function(cli,n)
    local d=hl.dsp
    local actions={
        close=d.window.close(),fullscreen=d.window.fullscreen(),float=d.window.float({action="toggle"}),
        scratch=d.workspace.toggle_special("noctis"),stash=d.window.move({workspace="special:noctis"})
    }
    for i=1,10 do
        actions["workspace"..i]=d.focus({workspace=i})
        actions["send"..i]=d.window.move({workspace=i})
    end
    for _,dir in ipairs({"left","right","up","down"}) do
        actions["focus"..dir]=d.focus({direction=dir})
        actions["move"..dir]=d.window.move({direction=dir})
    end
    for action,key in pairs(n.keys) do
        local repeatable=action=="louder" or action=="quieter" or action=="lightUp" or action=="lightDown"
        hl.bind(key,actions[action] or d.exec_cmd(cli..action),{repeating=repeatable,locked=key:match("^XF86")~=nil})
    end
    hl.bind("SUPER + mouse:272",d.window.drag(),{mouse=true})
    hl.bind("SUPER + mouse:273",d.window.resize(),{mouse=true})
end
