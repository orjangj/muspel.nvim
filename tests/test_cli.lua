local eq = MiniTest.expect.equality

local cli = require("muspel.cli")

describe("cli.decode", function()
    it("returns the data of a supported version", function()
        local data, err = cli.decode('{"version": 4, "issues": []}')

        eq({ data, err }, { { version = 4, issues = {} }, nil })
    end)

    it("refuses a version it does not know", function()
        local data, err = cli.decode('{"version": 5, "issues": []}')

        eq(data, nil)
        eq(err, "muspel: JSON version 5 is not supported; this plugin reads version 4")
    end)

    it("refuses output that is not JSON", function()
        local data, err = cli.decode("usage: muspel")

        eq(data, nil)
        eq(err:match("^muspel: output is not JSON") ~= nil, true)
    end)
end)

describe("cli.realm_root", function()
    it("takes the path before the reason", function()
        eq(cli.realm_root("/home/me/notes/muspel (your realm)\n"), "/home/me/notes/muspel")
    end)

    it("keeps a path with spaces", function()
        eq(cli.realm_root("/home/me/my notes (MUSPEL_REALM)\n"), "/home/me/my notes")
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
