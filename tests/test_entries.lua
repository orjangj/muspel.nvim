local eq = MiniTest.expect.equality

local entries = require("muspel.entries")
local helpers = require("tests.helpers")

describe("entries.from_list", function()
    it("gives no entries for an empty list", function()
        local data = { version = 4, drafts = {}, epics = {}, issues = {}, todos = {} }

        eq(entries.from_list(data, helpers.ROOT), {})
    end)

    it("orders entries by project, then epics, issues and todos, keeping the list's order", function()
        local refs = vim.tbl_map(function(e)
            return e.ref
        end, entries.from_list(helpers.list_data(), helpers.ROOT))

        eq(refs, { "api:1", "api:3", "api:4", "web:2", "web:5" })
    end)

    it("leaves drafts out, as the muspel list table does", function()
        local result = entries.from_list(helpers.list_data(), helpers.ROOT)

        eq(
            vim.tbl_contains(
                vim.tbl_map(function(e)
                    return e.ref
                end, result),
                "api:9"
            ),
            false
        )
    end)

    it("makes the path absolute under the realm root", function()
        local first = entries.from_list(helpers.list_data(), helpers.ROOT)[1]

        eq(first.path, "/realm/projects/api/issues/1-add-retries.md")
    end)

    it("shows an open issue's plan, a blocked issue's status and a todo's due date", function()
        local by_ref = {}
        for _, e in ipairs(entries.from_list(helpers.list_data(), helpers.ROOT)) do
            by_ref[e.ref] = e
        end

        eq({ by_ref["api:1"].status, by_ref["api:1"].when }, { "open", "next" })
        eq({ by_ref["web:5"].status, by_ref["web:5"].when }, { "blocked", "now" })
        eq({ by_ref["api:3"].status, by_ref["api:3"].when }, { "done", "-" })
        eq({ by_ref["api:4"].kind, by_ref["api:4"].when }, { "todo", "2027-01-10" })
    end)
end)

describe("entries.from_list with empty fields", function()
    it("shows - for an epic whose due is an empty string", function()
        local data = {
            version = 4,
            epics = {
                {
                    path = "projects/api/epics/1-e.md",
                    project = "api",
                    ref = "api:1",
                    title = "E",
                    status = "open",
                    due = "",
                },
            },
        }

        eq(entries.from_list(data, helpers.ROOT)[1].when, "-")
    end)
end)

describe("entries.text", function()
    it("pads each column to its widest cell, two spaces apart", function()
        local list = entries.from_list(helpers.list_data(), helpers.ROOT)

        local lines = entries.text(list)

        eq(lines[1], "api:1  issue  open     next        Add retries")
        eq(lines[5], "web:5  issue  blocked  now         Fix login")
    end)
end)

describe("entries.from_findings", function()
    it("turns each finding into a quickfix item at the note's first line", function()
        local data = {
            version = 4,
            findings = {
                { path = "projects/api/issues/1-a.md", level = "warning", message = "not scored" },
                { path = "projects/api/issues/2-b.md", level = "error", message = "bad due" },
            },
        }

        eq(entries.from_findings(data, helpers.ROOT), {
            { filename = "/realm/projects/api/issues/1-a.md", lnum = 1, type = "W", text = "not scored" },
            { filename = "/realm/projects/api/issues/2-b.md", lnum = 1, type = "E", text = "bad due" },
        })
    end)
end)
