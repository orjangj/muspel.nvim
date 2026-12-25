local M = {}

M.ROOT = "/realm"

-- The date the due dates of list_data are counted from: the epic web:2 is due in 45 days.
M.TODAY = "2027-01-15"

-- A `muspel list --json` result in two projects, in the order of the `muspel list` table: per project its epics,
-- then its issues.
function M.list_data()
    return {
        version = 8,
        issues = {
            {
                path = "projects/api/issues/1-add-retries.md",
                project = "api",
                ref = "api:1",
                title = "Add retries",
                type = "feature",
                status = "open",
                blocked = false,
                upstream = {},
                plan = "next",
                priority = 5,
                effective_priority = 5,
            },
            {
                path = "projects/api/issues/3-ship-v2.md",
                project = "api",
                ref = "api:3",
                title = "Ship v2",
                type = "task",
                status = "done",
                blocked = false,
                upstream = {},
                plan = "now",
                priority = 3,
                effective_priority = 3,
            },
            {
                path = "projects/api/issues/9-idea.md",
                project = "api",
                ref = "api:9",
                title = "Idea",
                status = "open",
                draft = true,
                blocked = false,
                upstream = {},
                plan = "backlog",
            },
            {
                path = "projects/web/issues/2-redesign.md",
                project = "web",
                ref = "web:2",
                title = "Redesign",
                type = "epic",
                status = "open",
                blocked = false,
                upstream = {},
                effective_due = "2027-03-01",
                priority = 8,
                effective_priority = 8,
                done = 0,
                total = 1,
            },
            {
                path = "projects/web/issues/5-fix-login.md",
                project = "web",
                ref = "web:5",
                title = "Fix login",
                type = "bug",
                status = "open",
                blocked = true,
                upstream = {},
                plan = "now",
                priority = 2.5,
                effective_priority = 9,
                raised_by = "api:1",
            },
        },
    }
end

return M
