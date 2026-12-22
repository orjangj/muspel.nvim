-- Hand-off to a tmux pane: the text goes through a named tmux buffer and is pasted as one bracketed paste.
local M = {}

M.BUFFER = "muspel"

---The tmux commands that paste text into opts.target; the first reads the text from stdin.
function M.commands(opts)
    local commands = {
        { "tmux", "load-buffer", "-b", M.BUFFER, "-" },
        { "tmux", "paste-buffer", "-p", "-d", "-b", M.BUFFER, "-t", opts.target },
    }
    if opts.auto_enter then
        table.insert(commands, { "tmux", "send-keys", "-t", opts.target, "Enter" })
    end
    return commands
end

---Send text to the pane, one command after the other; notify the first that fails.
function M.send(text, opts)
    local commands = M.commands(opts)
    local function step(i)
        if i > #commands then
            return
        end
        vim.system(commands[i], { stdin = i == 1 and text or nil, text = true }, function(result)
            if result.code ~= 0 then
                vim.schedule(function()
                    vim.notify("muspel: " .. vim.trim(result.stderr or "tmux failed"), vim.log.levels.ERROR)
                end)
                return
            end
            step(i + 1)
        end)
    end
    step(1)
end

return M
