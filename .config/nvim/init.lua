vim.opt.number=true
vim.opt.termguicolors=true
vim.opt.expandtab=true
vim.opt.shiftwidth=4
local function noctis()
    local t=dofile(vim.fn.expand("~/.config/noctis/colors.lua"))
    for key,fg in pairs({Normal=t.fg,Comment=t.muted,Keyword=t.accent,String=t.ok,Function=t.blue,Error=t.error}) do
        vim.api.nvim_set_hl(0,key,{fg=fg,bg=t.bg})
    end
end
vim.api.nvim_create_autocmd("FocusGained",{callback=noctis})
noctis()
