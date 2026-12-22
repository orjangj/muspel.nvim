local eq = MiniTest.expect.equality

local tmux = require("muspel.tmux")

describe("tmux.commands", function()
    it("loads the text into a named buffer and pastes it into the target pane", function()
        eq(tmux.commands({ target = "!", auto_enter = false }), {
            { "tmux", "load-buffer", "-b", "muspel", "-" },
            { "tmux", "paste-buffer", "-p", "-d", "-b", "muspel", "-t", "!" },
        })
    end)

    it("presses Enter after the paste when auto_enter is set", function()
        local commands = tmux.commands({ target = "%3", auto_enter = true })

        eq(commands[3], { "tmux", "send-keys", "-t", "%3", "Enter" })
    end)
end)
