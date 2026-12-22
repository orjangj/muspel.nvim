-- Run the tests headless and exit nonzero on any failure, a collection error included, so `make test` never hangs.
local file = _G.arg and _G.arg[1]
local ok, err = pcall(function()
    if file and file ~= "" then
        MiniTest.run_file(file)
    else
        MiniTest.run()
    end
end)
if not ok then
    io.stderr:write(tostring(err) .. "\n")
    vim.cmd("cquit 1")
end
