if vim.g.loaded_muspel then
    return
end
vim.g.loaded_muspel = true

local command = vim.api.nvim_create_user_command

command("MuspelList", function(cmd)
    require("muspel").list(cmd.fargs, cmd.bang)
end, { nargs = "*", bang = true, desc = "muspel: list this project's notes; ! for every project" })

command("MuspelCheck", function(cmd)
    require("muspel").check(cmd.fargs)
end, { nargs = "*", desc = "muspel: forge findings in the quickfix list" })

command("MuspelSend", function(cmd)
    local muspel = require("muspel")
    muspel.send(muspel.selected_refs(cmd.line1, cmd.line2))
end, { range = true, desc = "muspel: send note refs to the hand-off pane" })
