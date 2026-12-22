local eq = MiniTest.expect.equality

local config = require("muspel.config")

describe("config", function()
    before_each(function()
        config.setup()
    end)

    it("defaults to the muspel command, the quickfix list and no hand-off", function()
        eq({ config.get().cmd, config.get().picker, config.get().handoff }, { "muspel", "quickfix", nil })
    end)

    it("fills tmux defaults into a hand-off that names only the provider", function()
        config.setup({ handoff = { provider = "tmux" } })

        eq(config.get().handoff, { provider = "tmux", target = "!", auto_enter = false })
    end)

    it("refuses an unknown picker", function()
        local ok, err = pcall(config.setup, { picker = "fzf" })

        eq(ok, false)
        eq(err:match("picker must be 'quickfix' or 'telescope'") ~= nil, true)
    end)

    it("refuses an unknown hand-off provider", function()
        local ok, err = pcall(config.setup, { handoff = { provider = "screen" } })

        eq(ok, false)
        eq(err:match("handoff.provider must be 'tmux'") ~= nil, true)
    end)
end)
