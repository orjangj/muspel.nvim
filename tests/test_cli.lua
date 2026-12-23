local eq = MiniTest.expect.equality

local cli = require("muspel.cli")

describe("cli.decode", function()
    it("returns the data of a supported version", function()
        local data, err = cli.decode('{"version": 7, "issues": []}')

        eq({ data, err }, { { version = 7, issues = {} }, nil })
    end)

    it("refuses a version it does not know", function()
        local data, err = cli.decode('{"version": 5, "issues": []}')

        eq(data, nil)
        eq(err, "muspel: JSON version 5 is not supported; this plugin reads version 7")
    end)

    it("refuses output that is not JSON", function()
        local data, err = cli.decode("usage: muspel")

        eq(data, nil)
        eq(err:match("^muspel: output is not JSON") ~= nil, true)
    end)
end)

describe("cli.realm_args", function()
    it("keeps --realm and its value from the list arguments", function()
        eq(cli.realm_args({ "-p", "api", "--realm", "/r", "--all" }), { "--realm", "/r" })
    end)

    it("keeps --realm=value", function()
        eq(cli.realm_args({ "--realm=/r" }), { "--realm=/r" })
    end)

    it("gives nothing without --realm", function()
        eq(cli.realm_args({ "-p", "api" }), {})
    end)
end)

describe("cli.has_project", function()
    it("finds -p with its value apart", function()
        eq(cli.has_project({ "--all", "-p", "api" }), true)
    end)

    it("finds -p with its value attached and --project in both forms", function()
        eq({
            cli.has_project({ "-papi" }),
            cli.has_project({ "--project", "api" }),
            cli.has_project({ "--project=api" }),
        }, {
            true,
            true,
            true,
        })
    end)

    it("finds nothing in other arguments", function()
        eq(cli.has_project({ "--status", "open", "--all" }), false)
    end)
end)
