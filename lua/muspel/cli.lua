-- Running the muspel CLI and reading its versioned JSON.
local M = {}

M.VERSION = 5

---Decode `--json` output; nil and a message when it is not JSON or not a version this plugin reads.
function M.decode(stdout)
    local ok, data = pcall(vim.json.decode, stdout, { luanil = { object = true, array = true } })
    if not ok or type(data) ~= "table" then
        return nil, "muspel: output is not JSON: " .. vim.trim(stdout or ""):sub(1, 200)
    end
    if data.version ~= M.VERSION then
        return nil,
            ("muspel: JSON version %s is not supported; this plugin reads version %d"):format(
                tostring(data.version),
                M.VERSION
            )
    end
    return data
end

---The realm path from `muspel realm which`, which prints `<path> (<reason>)`.
function M.realm_root(stdout)
    local line = vim.split(stdout, "\n", { plain = true })[1]
    return (line:gsub("%s+%b()%s*$", ""))
end

---The `--realm` arguments among args, so `realm which` resolves the same realm as the listing.
function M.realm_args(args)
    for i, arg in ipairs(args) do
        if arg == "--realm" and args[i + 1] then
            return { arg, args[i + 1] }
        end
        if arg:match("^%-%-realm=") then
            return { arg }
        end
    end
    return {}
end

---Whether args already name a project: `-p api`, `-papi`, `--project api` or `--project=api`.
function M.has_project(args)
    for _, arg in ipairs(args) do
        if arg == "-p" or arg == "--project" or arg:match("^%-p.") or arg:match("^%-%-project=") then
            return true
        end
    end
    return false
end

---Call on_done with the project of nvim's working directory from `muspel project which`, or nil and the CLI's
---message when the directory is not a linked checkout.
function M.project(cmd, args, on_done)
    local command = vim.list_extend({ cmd, "project", "which" }, M.realm_args(args))
    vim.system(command, { text = true }, function(result)
        vim.schedule(function()
            if result.code ~= 0 then
                on_done(nil, vim.trim(result.stderr or ""))
                return
            end
            on_done(vim.trim(result.stdout))
        end)
    end)
end

---Run `<cmd> <args>` and call on_done(stdout) on the main loop, or notify the error.
function M.run(cmd, args, on_done)
    vim.system(vim.list_extend({ cmd }, args), { text = true }, function(result)
        vim.schedule(function()
            if result.code ~= 0 and (result.stdout or "") == "" then
                vim.notify("muspel: " .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
                return
            end
            on_done(result.stdout)
        end)
    end)
end

---Run a `--json` command and the matching `realm which`, then call on_done(data, root).
function M.json(cmd, args, on_done)
    M.run(cmd, vim.list_extend({ "realm", "which" }, M.realm_args(args)), function(which)
        M.run(cmd, vim.list_extend(vim.deepcopy(args), { "--json" }), function(stdout)
            local data, err = M.decode(stdout)
            if not data then
                vim.notify(err, vim.log.levels.ERROR)
                return
            end
            on_done(data, M.realm_root(which))
        end)
    end)
end

return M
