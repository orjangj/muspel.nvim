local eq = MiniTest.expect.equality

local refs = require("muspel.refs")

local NOTE = { "---", "id: 12", "type: bug", "status: open", "---", "", "# Title" }

describe("refs.from_note", function()
    it("builds the ref from the project folder and the id in the frontmatter", function()
        eq(refs.from_note("/realm/projects/api/issues/12-title.md", NOTE), "api:12")
    end)

    it("gives nil for a file outside a project folder", function()
        eq(refs.from_note("/realm/README.md", NOTE), nil)
    end)

    it("gives nil for a file without an id in its frontmatter", function()
        eq(refs.from_note("/realm/projects/api/ROADMAP.md", { "# api" }), nil)
    end)

    it("ignores an id line after the frontmatter", function()
        local lines = { "---", "type: bug", "---", "id: 4" }

        eq(refs.from_note("/realm/projects/api/issues/4-x.md", lines), nil)
    end)
end)

describe("refs.text", function()
    it("joins the refs with spaces by default", function()
        eq(refs.text({ "api:1", "web:5" }, nil), "api:1 web:5")
    end)

    it("uses the configured format", function()
        local format = function(list)
            return "Work on " .. table.concat(list, ", ")
        end

        eq(refs.text({ "api:1", "web:5" }, format), "Work on api:1, web:5")
    end)
end)
