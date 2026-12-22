-- Notes and findings from muspel's JSON, as entries for a list.
local M = {}

local KINDS = { { "epic", "epics" }, { "issue", "issues" }, { "todo", "todos" } }

local function status(row)
    return (row.status == "open" and row.blocked) and "blocked" or row.status
end

-- The first value that is set: neither nil nor an empty string.
local function first_set(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if value ~= nil and value ~= "" then
            return value
        end
    end
    return "-"
end

local function when(kind, row)
    if kind == "issue" then
        return row.status == "open" and first_set(row.plan) or "-"
    end
    return first_set(row.effective_due, row.due)
end

---The notes of a `muspel list --json` result, in the order of the `muspel list` table: by project, then epics,
---issues and todos, each in the list's own order. Drafts are left out, as the table leaves them out.
function M.from_list(data, root)
    local projects, seen = {}, {}
    for _, pair in ipairs(KINDS) do
        for _, row in ipairs(data[pair[2]] or {}) do
            if not seen[row.project] then
                seen[row.project] = true
                table.insert(projects, row.project)
            end
        end
    end
    table.sort(projects)
    local result = {}
    for _, project in ipairs(projects) do
        for _, pair in ipairs(KINDS) do
            local kind, key = pair[1], pair[2]
            for _, row in ipairs(data[key] or {}) do
                if row.project == project then
                    table.insert(result, {
                        ref = row.ref,
                        kind = kind,
                        status = first_set(status(row)),
                        when = when(kind, row),
                        title = row.title,
                        path = root .. "/" .. row.path,
                    })
                end
            end
        end
    end
    return result
end

---One line per entry, columns padded to their widest cell, two spaces apart.
function M.text(list)
    local fields = { "ref", "kind", "status", "when" }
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
