local eq = MiniTest.expect.equality

local entries = require("muspel.entries")
local helpers = require("tests.helpers")

describe("entries.from_list", function()
    it("gives no entries for an empty list", function()
        local data = { version = 8, issues = {} }

        eq(entries.from_list(data, helpers.ROOT, helpers.TODAY), {})
    end)

    it("keeps the order of the list", function()
        local refs = vim.tbl_map(function(e)
            return e.ref
        end, entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY))

        eq(refs, { "api:1", "api:3", "api:9", "web:2", "web:5" })
    end)

    it("lists a draft without a type as - with draft as its status", function()
        local draft = vim.tbl_filter(function(e)
            return e.ref == "api:9"
        end, entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY))[1]

        eq({ draft.type, draft.status, draft.plan, draft.due, draft.priority }, { "-", "draft", "backlog", "-", "-" })
    end)

    it("makes the path absolute under the realm root", function()
        local first = entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY)[1]

        eq(first.path, "/realm/projects/api/issues/1-add-retries.md")
    end)

    it("shows an open issue's plan, a blocked issue's status and an epic's days left", function()
        local by_ref = {}
        for _, e in ipairs(entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY)) do
            by_ref[e.ref] = e
        end

        eq({ by_ref["api:1"].status, by_ref["api:1"].plan, by_ref["api:1"].due }, { "open", "next", "-" })
        eq({ by_ref["web:5"].status, by_ref["web:5"].plan }, { "blocked", "now" })
        eq({ by_ref["api:3"].status, by_ref["api:3"].plan }, { "done", "-" })
        eq({ by_ref["web:2"].type, by_ref["web:2"].plan, by_ref["web:2"].due }, { "epic", "-", "+45d" })
    end)
end)

describe("entries.from_list with unset fields", function()
    it("shows - for an epic without a due date", function()
        local data = {
            version = 8,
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

        eq(entries.from_list(data, helpers.ROOT, helpers.TODAY)[1].due, "-")
    end)

    it("shows 0d for a due date today and a negative count when it is past", function()
        local data = helpers.list_data()
        data.issues[1].effective_due = "2027-01-15"
        data.issues[2].effective_due = "2027-01-12"

        local list = entries.from_list(data, helpers.ROOT, helpers.TODAY)

        eq({ list[1].due, list[2].due }, { "0d", "-3d" })
    end)
end)

describe("entries.from_list priority", function()
    it("shows the own priority, or the raised one with ^", function()
        local by_ref = {}
        for _, e in ipairs(entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY)) do
            by_ref[e.ref] = e
        end

        eq({ by_ref["api:1"].priority, by_ref["web:2"].priority, by_ref["web:5"].priority }, { "5", "8", "9^" })
    end)
end)

describe("entries.short_ref", function()
    local GH_ISSUE = "https://github.com/acme/shop/issues/12"
    local GH_PR = "https://github.com/acme/shop/pull/7"
    local JIRA = "https://acme.atlassian.net/browse/API-18"
    local BB_PR = "https://bitbucket.org/acme/web/pull-requests/1"

    it("is empty for no links", function()
        eq(entries.short_ref({}), "")
    end)

    it("shows a GitHub issue or pull request as owner/repo#N", function()
        eq({ entries.short_ref({ GH_ISSUE }), entries.short_ref({ GH_PR }) }, { "acme/shop#12", "acme/shop#7" })
    end)

    it("shows a Jira link as its key", function()
        eq(entries.short_ref({ JIRA }), "API-18")
    end)

    it("shows a Bitbucket pull request as owner/repo#N", function()
        eq(entries.short_ref({ BB_PR }), "acme/web#1")
    end)

    it("shows another link as its last path part", function()
        eq(entries.short_ref({ "https://example.com/tickets/77/" }), "77")
    end)

    it("counts the links after the first", function()
        eq(entries.short_ref({ GH_ISSUE, JIRA, BB_PR }), "acme/shop#12 +2")
    end)
end)

describe("entries.from_list upstream", function()
    it("shows - for a note without upstream links", function()
        eq(entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY)[1].upstream, "-")
    end)

    it("shows the short label of a note's upstream links", function()
        local data = helpers.list_data()
        data.issues[1].upstream = { "https://github.com/acme/shop/issues/12" }

        eq(entries.from_list(data, helpers.ROOT, helpers.TODAY)[1].upstream, "acme/shop#12")
    end)
end)

describe("entries.text", function()
    it("pads each column to its widest cell, two spaces apart", function()
        local list = entries.from_list(helpers.list_data(), helpers.ROOT, helpers.TODAY)

        local lines = entries.text(list)

        eq(lines[1], "api:1  feature  open     next     -     5   Add retries")
        eq(lines[5], "web:5  bug      blocked  now      -     9^  Fix login")
    end)

    it("adds an upstream column before the title when a note has upstream links", function()
        local data = helpers.list_data()
        data.issues[1].upstream = { "https://github.com/acme/shop/issues/12" }

        local lines = entries.text(entries.from_list(data, helpers.ROOT, helpers.TODAY))

        eq(lines[1], "api:1  feature  open     next     -     5   acme/shop#12  Add retries")
        eq(lines[5], "web:5  bug      blocked  now      -     9^  -             Fix login")
    end)
end)

describe("entries.from_findings", function()
    it("turns each finding into a quickfix item at the note's first line", function()
        local data = {
            version = 8,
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
