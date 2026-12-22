local M = {}

local PICKERS = { quickfix = true, telescope = true }
local TMUX_DEFAULTS = { target = "!", auto_enter = false }

local defaults = {
    -- The muspel command, or a path to it.
    cmd = "muspel",
    -- Where :Muspel list shows notes: "quickfix" or "telescope".
    picker = "quickfix",
    -- Where :Muspel send pastes refs. nil turns hand-off off.
    -- Example: { provider = "tmux", target = "!", auto_enter = false }
    handoff = nil,
    -- function(refs) returning the text to send; nil sends the refs joined by spaces.
    format = nil,
}

M.options = vim.deepcopy(defaults)

function M.setup(opts)
    local options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
    if not PICKERS[options.picker] then
        error("muspel: picker must be 'quickfix' or 'telescope', not '" .. tostring(options.picker) .. "'")
    end
    if options.handoff ~= nil then
        if options.handoff.provider ~= "tmux" then
            error("muspel: handoff.provider must be 'tmux', not '" .. tostring(options.handoff.provider) .. "'")
        end
        options.handoff = vim.tbl_extend("keep", options.handoff, TMUX_DEFAULTS)
    end
    M.options = options
end

function M.get()
    return M.options
end

return M
