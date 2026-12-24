local eq = MiniTest.expect.equality

local ROOT = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local BIN = ROOT .. "/tests/fixtures/bin"

local child = MiniTest.new_child_neovim()
local log

local function log_lines()
    return vim.fn.filereadable(log) == 1 and vim.fn.readfile(log) or {}
end

-- Wait until the child's quickfix list has a title starting with prefix; the CLI runs asynchronously.
local function wait_for_qf(prefix)
    vim.wait(5000, function()
        return vim.startswith(child.lua_get("vim.fn.getqflist({ title = 1 }).title"), prefix)
    end, 20)
end

local function count_lines(line)
    return #vim.tbl_filter(function(l)
        return l == line
    end, log_lines())
end

local function wait_for_log(pattern)
    vim.wait(5000, function()
        return vim.iter(log_lines()):any(function(line)
            return line:match(pattern) ~= nil
        end)
    end, 20)
end

local function messages()
    return child.cmd_capture("messages")
end

describe("commands", function()
    before_each(function()
        log = vim.fn.tempname()
        child.restart({ "-u", ROOT .. "/tests/minimal_init.lua" })
        child.lua("vim.env.PATH = ...", { BIN .. ":" .. vim.env.PATH })
        child.lua("vim.env.MUSPEL_TEST_LOG = ...", { log })
        child.lua("vim.cmd.runtime('plugin/muspel.lua')")
        child.lua("require('muspel').setup(...)", { { handoff = { provider = "tmux", target = "%9" } } })
    end)

    after_each(function()
        child.stop()
    end)

    it("list passes its arguments to muspel list --json and fills the quickfix list", function()
        child.cmd("MuspelList -p api")
        wait_for_qf("muspel list")

        local items = child.lua_get("vim.tbl_map(function(i) return i.text end, vim.fn.getqflist())")
        eq(items, { "api:1  feature  open  next  -  5   Add retries", "api:2  bug      open  now   -  13  Fix login" })
        eq(vim.tbl_contains(log_lines(), "muspel list -p api --json"), true)
    end)

    it("list looks up the current project and lists only its notes", function()
        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'api'")

        child.cmd("MuspelList --status open")
        wait_for_qf("muspel list")

        eq(vim.tbl_contains(log_lines(), "muspel project which"), true)
        eq(vim.tbl_contains(log_lines(), "muspel list -p api --status open --json"), true)
    end)

    it("list looks up the current project once per working directory", function()
        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'api'")

        child.cmd("MuspelList")
        wait_for_qf("muspel list")
        child.lua("vim.fn.setqflist({}, 'r', { title = '' })")
        child.cmd("MuspelList")
        wait_for_qf("muspel list")

        eq(count_lines("muspel project which"), 1)
        eq(count_lines("muspel list -p api --json"), 2)
    end)

    it("list looks up the project again in another working directory", function()
        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'api'")
        child.cmd("MuspelList")
        wait_for_qf("muspel list")
        child.lua("vim.fn.setqflist({}, 'r', { title = '' })")

        child.cmd("cd " .. vim.fn.tempname():match("^(.*)/"))
        child.cmd("MuspelList")
        wait_for_qf("muspel list")

        eq(count_lines("muspel project which"), 2)
    end)

    it("list looks up an unlinked working directory again, so a link made later is seen", function()
        child.cmd("MuspelList")
        wait_for_qf("muspel list")
        child.lua("vim.fn.setqflist({}, 'r', { title = '' })")

        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'api'")
        child.cmd("MuspelList")
        wait_for_qf("muspel list")

        eq(count_lines("muspel project which"), 2)
        eq(count_lines("muspel list -p api --json"), 1)
    end)

    it("MuspelList! lists every project without looking up the current one", function()
        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'api'")

        child.cmd("MuspelList!")
        wait_for_qf("muspel list")

        eq(vim.tbl_contains(log_lines(), "muspel list --json"), true)
        eq(vim.tbl_contains(log_lines(), "muspel project which"), false)
    end)

    it("list with -p keeps it and does not look up the current project", function()
        child.lua("vim.env.MUSPEL_TEST_PROJECT = 'web'")

        child.cmd("MuspelList -p api")
        wait_for_qf("muspel list")

        eq(vim.tbl_contains(log_lines(), "muspel list -p api --json"), true)
        eq(vim.tbl_contains(log_lines(), "muspel project which"), false)
    end)

    it("list outside a linked checkout lists every project and says why", function()
        child.cmd("MuspelList")
        wait_for_qf("muspel list")

        eq(vim.tbl_contains(log_lines(), "muspel list --json"), true)
        eq(messages():match("not linked to a project; listing every project") ~= nil, true)
    end)

    it("list runs no muspel realm which: the JSON names the realm", function()
        child.cmd("MuspelList -p api")
        wait_for_qf("muspel list")

        eq(log_lines(), { "muspel list -p api --json" })
    end)

    it("list points each quickfix item at the note under the realm", function()
        child.cmd("MuspelList")
        wait_for_qf("muspel list")

        eq(child.lua_get("vim.fn.bufname(vim.fn.getqflist()[1].bufnr)"), "/realm/projects/api/issues/1-add-retries.md")
    end)

    it("check puts forge findings in the quickfix list", function()
        child.cmd("MuspelCheck")
        wait_for_qf("muspel check")

        eq(child.lua_get("vim.fn.getqflist()[1].text"), "not scored")
        eq(child.lua_get("vim.fn.getqflist()[1].type"), "W")
        eq(vim.tbl_contains(log_lines(), "muspel forge --check --json"), true)
    end)

    it("send pastes the refs of the selected quickfix lines into the tmux pane", function()
        child.cmd("MuspelList")
        wait_for_qf("muspel list")
        child.cmd("copen")

        child.cmd("1,2MuspelSend")
        wait_for_log("^tmux paste%-buffer")

        eq(vim.tbl_contains(log_lines(), "stdin api:1 api:2"), true)
        eq(vim.tbl_contains(log_lines(), "tmux paste-buffer -p -d -b muspel -t %9"), true)
    end)

    it("send hands off the note in the current buffer", function()
        local note = vim.fn.tempname() .. "/projects/web/issues/7-x.md"
        vim.fn.mkdir(vim.fn.fnamemodify(note, ":h"), "p")
        vim.fn.writefile({ "---", "id: 7", "---", "# X" }, note)
        child.cmd("edit " .. note)

        child.cmd("MuspelSend")
        wait_for_log("^tmux paste%-buffer")

        eq(vim.tbl_contains(log_lines(), "stdin web:7"), true)
    end)

    it("send without a hand-off says so and runs nothing", function()
        child.lua("require('muspel').setup({})")
        child.cmd("MuspelList")
        wait_for_qf("muspel list")
        child.cmd("copen")

        child.cmd("MuspelSend")

        eq(messages():match("hand%-off is not configured") ~= nil, true)
        eq(
            vim.iter(log_lines()):any(function(line)
                return vim.startswith(line, "tmux")
            end),
            false
        )
    end)
end)
