-- Notes and findings from muspel's JSON, as entries for a list.
local M = {}

---The status the `muspel list` table shows: `draft` for an open issue that is not ranked yet, `blocked` for an open
---note that waits for open work, else the stored status.
local function status(row)
    if row.status == "open" and row.draft then
        return "draft"
    end
    return (row.status == "open" and row.blocked) and "blocked" or row.status
end

---An open issue's plan, else its due date: an epic's own, or the one an issue is ranked by.
local function when(row)
    if row.type ~= "epic" and row.status == "open" and row.plan then
        return row.plan
    end
    return row.effective_due or row.due or "-"
end

---The priority as `muspel list` shows it: `3`, `9^` when an issue it blocks raises it to 9, `-` for a draft.
local function priority(row)
    if row.raised_by then
        return ("%g^"):format(row.effective_priority)
    end
    return row.priority and ("%g"):format(row.priority) or "-"
end

---The notes of a `muspel list --json` result, in the list's order, which is the order of the `muspel list` table.
---Epics and drafts are among them.
function M.from_list(data, root)
    return vim.tbl_map(function(row)
        return {
            ref = row.ref,
            type = row.type or "-",
            status = status(row) or "-",
            when = when(row),
            priority = priority(row),
            title = row.title,
            path = root .. "/" .. row.path,
        }
    end, data.issues or {})
end

---One line per entry, columns padded to their widest cell, two spaces apart.
function M.text(list)
    local fields = { "ref", "type", "status", "when", "priority" }
    local widths = {}
    for _, field in ipairs(fields) do
        widths[field] = 0
        for _, e in ipairs(list) do
            widths[field] = math.max(widths[field], #e[field])
        end
    end
    return vim.tbl_map(function(e)
        local cells = {}
        for _, field in ipairs(fields) do
            table.insert(cells, e[field] .. (" "):rep(widths[field] - #e[field]))
        end
        table.insert(cells, e.title)
        return table.concat(cells, "  ")
    end, list)
end

---Quickfix items for the findings of a `muspel forge --check --json` result.
function M.from_findings(data, root)
    return vim.tbl_map(function(f)
        return {
            filename = root .. "/" .. f.path,
            lnum = 1,
            type = f.level == "error" and "E" or "W",
            text = f.message,
        }
    end, data.findings or {})
end

return M
