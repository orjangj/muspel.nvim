# muspel.nvim

A Neovim plugin over the muspel CLI: `:MuspelList`, `:MuspelCheck` and `:MuspelSend`, flat commands as `:h dev-excmd`
recommends, so `!` and ranges work per command. See README.md for behaviour.

## Rules

- The plugin reads only the CLI's `--json` output and `muspel project which`. It never parses notes, except the
  `id` in a note's frontmatter for `:MuspelSend` from a note buffer. A field the plugin needs goes into the CLI's
  JSON, not into a parser here.
- `cli.VERSION` is the JSON version the plugin reads. Bump it only after checking the CLI's changes to the JSON.
- Hand-off stays agent-agnostic: a provider pastes text into a terminal pane. tmux is the only provider so far.
- No default keymaps.

## Checks

Work test-first. Tests use mini.test in busted style (`describe`, `it`, `before_each`), with
`local eq = MiniTest.expect.equality`, so they carry over to busted.

```sh
make test
make format    # stylua; check with `stylua --check lua plugin tests`
```

Pure modules (`entries`, `cli` parsing, `refs`, `tmux.commands`, `config`) get unit tests. Commands get tests in
`tests/test_commands.lua`, which drive a child Neovim against the stand-in `muspel` and `tmux` scripts in
`tests/fixtures/bin`.
