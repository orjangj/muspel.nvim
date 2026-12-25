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

---An open issue's plan; `-` for an epic or a closed issue.
local function plan(row)
    return (row.type ~= "epic" and row.status == "open" and row.plan) or "-"
end

---The day number of a `YYYY-MM-DD` date, at noon so a daylight saving change does not shift it.
local function day(date)
    local y, m, d = date:match("^(%d+)-(%d+)-(%d+)$")
    return math.floor(os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }) / 86400)
end

---The days left to the date a note is ranked by, as `muspel list` shows them: `+12d`, `0d`, `-3d`, or `-`.
local function due(row, today)
    if not row.effective_due then
        return "-"
    end
    local left = day(row.effective_due) - day(today)
    return left == 0 and "0d" or ("%+dd"):format(left)
end

---The priority as `muspel list` shows it: `3`, `9^` when an issue it blocks raises it to 9, `-` for a draft.
local function priority(row)
    if row.raised_by then
        return ("%g^"):format(row.effective_priority)
    end
    return row.priority and ("%g"):format(row.priority) or "-"
end

---True when the rest of a link after its number is empty, a `/`, or a query or fragment, as muspel accepts it.
local function ends_link(rest)
    return rest:match("^/?$") ~= nil or rest:match("^/?[?#]") ~= nil
end

---The label of one upstream link: `owner/repo#N` for a GitHub issue or pull request and a Bitbucket pull request,
---the key for a Jira link, else the link's last path part.
local function label(url)
    local _, key, rest = url:match("^https://([%l%d%-]+)%.atlassian%.net/browse/(%u[%u%d_]*%-%d+)(.*)$")
    if key and ends_link(rest) then
        return key
    end
    local owner, repo, kind, number
    owner, repo, kind, number, rest = url:match("^https://github%.com/([^/]+)/([^/]+)/(%a+)/(%d+)(.*)$")
    if owner and (kind == "issues" or kind == "pull") and ends_link(rest) then
        return ("%s/%s#%s"):format(owner, repo, number)
    end
    owner, repo, number, rest = url:match("^https://bitbucket%.org/([^/]+)/([^/]+)/pull%-requests/(%d+)(.*)$")
    if owner and (rest == "" or rest:sub(1, 1) == "/") then
        return ("%s/%s#%s"):format(owner, repo, number)
    end
    return (url:gsub("/+$", "")):match("([^/]*)$")
end

---A short label for a note's upstream links, as the UPSTREAM column of `muspel list` shows it: the first link's
---label, then `+N` for the N others; "" for none.
function M.short_ref(urls)
    if #urls == 0 then
        return ""
    end
    return label(urls[1]) .. (#urls > 1 and (" +%d"):format(#urls - 1) or "")
end

---The notes of a `muspel list --json` result, in the list's order, which is the order of the `muspel list` table.
---Epics and drafts are among them. today: `YYYY-MM-DD` to count due dates from; the real date when nil.
function M.from_list(data, root, today)
    today = today or os.date("%Y-%m-%d")
    return vim.tbl_map(function(row)
        return {
            ref = row.ref,
            type = row.type or "-",
            status = status(row) or "-",
            plan = plan(row),
            due = due(row, today),
            priority = priority(row),
            upstream = row.upstream and #row.upstream > 0 and M.short_ref(row.upstream) or "-",
            title = row.title,
            path = root .. "/" .. row.path,
        }
    end, data.issues or {})
end

---One line per entry, columns padded to their widest cell, two spaces apart. The upstream column comes before the
---title, and only when an entry has upstream links.
function M.text(list)
    local fields = { "ref", "type", "status", "plan", "due", "priority" }
    if vim.iter(list):any(function(e)
        return e.upstream ~= "-"
    end) then
        table.insert(fields, "upstream")
    end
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
