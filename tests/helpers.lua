local M = {}

M.ROOT = "/realm"

-- A `muspel list --json` result with one note of each kind in two projects.
function M.list_data()
    return {
        version = 6,
        epics = {
            {
                path = "projects/web/epics/2-redesign.md",
                project = "web",
                ref = "web:2",
                title = "Redesign",
                status = "open",
            },
        },
        issues = {
            {
                path = "projects/web/issues/5-fix-login.md",
                project = "web",
                ref = "web:5",
                title = "Fix login",
                status = "open",
                blocked = true,
                plan = "now",
                type = "bug",
            },
            {
                path = "projects/api/issues/1-add-retries.md",
                project = "api",
                ref = "api:1",
                title = "Add retries",
                status = "open",
                blocked = false,
                plan = "next",
                type = "feature",
            },
            {
                path = "projects/api/issues/3-ship-v2.md",
                project = "api",
                ref = "api:3",
                title = "Ship v2",
                status = "done",
                blocked = false,
                plan = "now",
                type = "task",
            },
            {
                path = "projects/api/issues/9-idea.md",
                project = "api",
                ref = "api:9",
                title = "Idea",
                status = "open",
                draft = true,
                blocked = false,
                plan = "backlog",
            },
        },
        todos = {
            {
                path = "projects/api/todos/4-renew-cert.md",
                project = "api",
                ref = "api:4",
                title = "Renew cert",
                status = "open",
                blocked = false,
                due = "2027-01-10",
            },
        },
    }
end

return M
