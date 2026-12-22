-- Refs (`<project>:<id>`) of notes, and the text sent for them.
local M = {}

---The ref of a note from its path and lines: the project folder after `projects/` and the `id` in its frontmatter.
function M.from_note(path, lines)
    local project = path:match("/projects/([^/]+)/")
    if not project or lines[1] ~= "---" then
        return nil
    end
    for i = 2, #lines do
        if lines[i] == "---" then
            return nil
        end
        local id = lines[i]:match("^id:%s*(%d+)%s*$")
        if id then
            return project .. ":" .. id
        end
    end
    return nil
end

---The text to hand off for refs: format(refs) when set, else the refs joined by spaces.
function M.text(list, format)
    if format then
        return format(list)
    end
    return table.concat(list, " ")
end

return M
