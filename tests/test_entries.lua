local eq = MiniTest.expect.equality

local entries = require("muspel.entries")
local helpers = require("tests.helpers")

describe("entries.from_list", function()
    it("gives no entries for an empty list", function()
        local data = { version = 7, issues = {} }

        eq(entries.from_list(data, helpers.ROOT), {})
    end)

    it("keeps the order of the list", function()
        local refs = vim.tbl_map(function(e)
            return e.ref
        end, entries.from_list(helpers.list_data(), helpers.ROOT))

        eq(refs, { "api:1", "api:3", "api:9", "web:2", "web:5" })
    end)

    it("lists a draft without a type as - with draft as its status", function()
        local draft = vim.tbl_filter(function(e)
            return e.ref == "api:9"
        end, entries.from_list(helpers.list_data(), helpers.ROOT))[1]

        eq({ draft.type, draft.status, draft.when, draft.priority }, { "-", "draft", "backlog", "-" })
    end)

    it("makes the path absolute under the realm root", function()
        local first = entries.from_list(helpers.list_data(), helpers.ROOT)[1]

        eq(first.path, "/realm/projects/api/issues/1-add-retries.md")
    end)

    it("shows an open issue's plan, a blocked issue's status and an epic's due date", function()
        local by_ref = {}
        for _, e in ipairs(entries.from_list(helpers.list_data(), helpers.ROOT)) do
            by_ref[e.ref] = e
        end

        eq({ by_ref["api:1"].status, by_ref["api:1"].when }, { "open", "next" })
        eq({ by_ref["web:5"].status, by_ref["web:5"].when }, { "blocked", "now" })
        eq({ by_ref["api:3"].status, by_ref["api:3"].when }, { "done", "-" })
        eq({ by_ref["web:2"].type, by_ref["web:2"].when }, { "epic", "2027-03-01" })
    end)
end)

describe("entries.from_list with unset fields", function()
    it("shows - for an epic without a due date", function()
        local data = {
            version = 7,
            issues = {
                {
                    path = "projects/api/issues/1-e.md",
                    project = "api",
                    ref = "api:1",
                    title = "E",
                    type = "epic",
                    status = "open",
                },
            },
        }

        eq(entries.from_list(data, helpers.ROOT)[1].when, "-")
    end)
end)

describe("entries.from_list priority", function()
    it("shows the own priority, or the raised one with ^", function()
        local by_ref = {}
        for _, e in ipairs(entries.from_list(helpers.list_data(), helpers.ROOT)) do
            by_ref[e.ref] = e
        end

        eq({ by_ref["api:1"].priority, by_ref["web:2"].priority, by_ref["web:5"].priority }, { "5", "8", "9^" })
    end)
end)

describe("entries.text", function()
    it("pads each column to its widest cell, two spaces apart", function()
        local list = entries.from_list(helpers.list_data(), helpers.ROOT)

        local lines = entries.text(list)

        eq(lines[1], "api:1  feature  open     next        5   Add retries")
        eq(lines[5], "web:5  bug      blocked  now         9^  Fix login")
    end)
end)

describe("entries.from_findings", function()
    it("turns each finding into a quickfix item at the note's first line", function()
        local data = {
            version = 7,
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
