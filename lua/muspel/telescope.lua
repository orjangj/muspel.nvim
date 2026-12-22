-- A Telescope picker over muspel list entries: Enter opens the note, the preview shows it, <C-s> hands off the
-- selected notes (or the current one).
local M = {}

function M.pick(list, send)
    local action_state = require("telescope.actions.state")
    local actions = require("telescope.actions")
    local conf = require("telescope.config").values
    local finders = require("telescope.finders")
    local pickers = require("telescope.pickers")
    local lines = require("muspel.entries").text(list)
    local rows = {}
    for i, e in ipairs(list) do
        table.insert(rows, { entry = e, line = lines[i] })
    end

    pickers
        .new({}, {
            prompt_title = "muspel",
            finder = finders.new_table({
                results = rows,
                entry_maker = function(row)
                    return {
                        value = row.entry,
                        display = row.line,
                        ordinal = row.line,
                        path = row.entry.path,
                        filename = row.entry.path,
                    }
                end,
            }),
            sorter = conf.generic_sorter({}),
            previewer = conf.file_previewer({}),
            attach_mappings = function(prompt_bufnr, map)
                map({ "i", "n" }, "<C-s>", function()
                    local picker = action_state.get_current_picker(prompt_bufnr)
                    local selected = picker:get_multi_selection()
                    if #selected == 0 then
                        selected = { action_state.get_selected_entry() }
                    end
                    actions.close(prompt_bufnr)
                    send(vim.tbl_map(function(s)
                        return s.value.ref
                    end, selected))
                end)
                return true
            end,
        })
        :find()
end

return M
