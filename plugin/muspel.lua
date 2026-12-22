if vim.g.loaded_muspel then
    return
end
vim.g.loaded_muspel = true

vim.api.nvim_create_user_command("Muspel", function(cmd)
    require("muspel").command(cmd)
end, {
    nargs = "+",
    range = true,
    bang = true,
    desc = "muspel: list notes (! for every project), check the realm, send refs",
    complete = function(arglead, cmdline)
        if #vim.split(cmdline, "%s+", { trimempty = true }) > (arglead == "" and 1 or 2) then
            return {}
        end
        return vim.tbl_filter(function(sub)
            return vim.startswith(sub, arglead)
        end, require("muspel").SUBCOMMANDS)
    end,
})
