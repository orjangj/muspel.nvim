local cli = require("muspel.cli")
local config = require("muspel.config")
local entries = require("muspel.entries")
local refs = require("muspel.refs")

local M = {}

M.SUBCOMMANDS = { "list", "check", "send" }

local LIST_TITLE = "muspel list"

function M.setup(opts)
    config.setup(opts)
end

local function show_quickfix(title, items)
    vim.fn.setqflist({}, " ", { title = title, items = items })
    vim.cmd("botright copen")
end

local function show_list(args)
    local opts = config.get()
    cli.json(opts.cmd, vim.list_extend({ "list" }, args), function(data, root)
        local list = entries.from_list(data, root)
        if #list == 0 then
            vim.notify("muspel: no notes", vim.log.levels.INFO)
            return
        end
        if opts.picker == "telescope" then
            require("muspel.telescope").pick(list, M.send)
            return
        end
        local lines = entries.text(list)
        local items = {}
        for i, e in ipairs(list) do
            table.insert(items, { filename = e.path, lnum = 1, text = lines[i], user_data = { ref = e.ref } })
        end
        show_quickfix(table.concat(vim.list_extend({ LIST_TITLE }, args), " "), items)
    end)
end

---List notes with `muspel list --json <args>` in the configured picker: the notes of nvim's current project, or
---of every project when all is set, args name a project, or the working directory is not a linked checkout.
function M.list(args, all)
    args = args or {}
    if all or cli.has_project(args) then
        show_list(args)
        return
    end
    cli.project(config.get().cmd, args, function(project)
        if not project then
            vim.notify("muspel: " .. vim.fn.getcwd() .. " is not linked to a project; listing every project")
            show_list(args)
            return
        end
        show_list(vim.list_extend({ "-p", project }, args))
    end)
end

---Put the findings of `muspel forge --check` in the quickfix list.
function M.check(args)
    args = args or {}
    cli.json(config.get().cmd, vim.list_extend({ "forge", "--check" }, args), function(data, root)
        local items = entries.from_findings(data, root)
        if #items == 0 then
            vim.notify("muspel: no findings", vim.log.levels.INFO)
            return
        end
        show_quickfix("muspel check", items)
    end)
end

---The refs to send: the muspel list entries on lines first..last of the quickfix window, or the note in the
---current buffer.
function M.selected_refs(first, last)
    if vim.bo.buftype == "quickfix" then
        local qf = vim.fn.getqflist({ title = 1, items = 1 })
        if vim.startswith(qf.title, LIST_TITLE) then
            local list = {}
            for i = first, last do
                local data = qf.items[i] and qf.items[i].user_data
                if type(data) == "table" and data.ref then
                    table.insert(list, data.ref)
                end
            end
            return list
        end
        return {}
    end
    local ref = refs.from_note(vim.api.nvim_buf_get_name(0), vim.api.nvim_buf_get_lines(0, 0, 50, false))
    return ref and { ref } or {}
end

---Hand refs off to the configured pane.
function M.send(list)
    local opts = config.get()
    if not opts.handoff then
        vim.notify("muspel: hand-off is not configured; set `handoff` in setup()", vim.log.levels.WARN)
        return
    end
    if #list == 0 then
        vim.notify("muspel: no note to send", vim.log.levels.WARN)
        return
    end
    require("muspel.tmux").send(refs.text(list, opts.format), opts.handoff)
end

---The :Muspel command.
function M.command(cmd)
    local sub, args = cmd.fargs[1], vim.list_slice(cmd.fargs, 2)
    if sub == "list" or sub == "list!" then
        M.list(args, cmd.bang or sub == "list!")
    elseif sub == "check" then
        M.check(args)
    elseif sub == "send" then
        M.send(M.selected_refs(cmd.line1, cmd.line2))
    else
        error("muspel: unknown subcommand '" .. tostring(sub) .. "'; use one of " .. table.concat(M.SUBCOMMANDS, ", "))
    end
end

return M
