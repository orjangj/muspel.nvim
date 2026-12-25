# muspel.nvim

Browse the notes of a [muspel](https://github.com/orjangj/muspel) realm from Neovim, see what `muspel forge` finds
wrong with them, and paste the refs of the notes you pick into the terminal pane where your agent runs.

The plugin only runs the `muspel` command and reads its `--json` output, so it works with any realm the command
finds. It needs Neovim 0.10 or later and `muspel` on your `PATH`.

## Setup

With lazy.nvim:

```lua
{
    dir = "~/projects/git/muspel.nvim",
    cmd = { "MuspelList", "MuspelCheck", "MuspelSend" },
    opts = {
        picker = "telescope",
        handoff = { provider = "tmux", target = "!" },
    },
}
```

Every option, with its default:

```lua
require("muspel").setup({
    cmd = "muspel",       -- the muspel command, or a path to it
    picker = "quickfix",  -- where :MuspelList shows notes: "quickfix" or "telescope"
    handoff = nil,        -- where :MuspelSend pastes refs; nil turns hand-off off
    format = nil,         -- function(refs) returning the text to send
})
```

The plugin sets no keymaps. Bind the commands below to keys you choose.

## Commands

`:MuspelList [args]` lists the open epics and issues of the project you work in, in the order of the
`muspel list` table. The project is the one `muspel project which` names for Neovim's working directory. It
includes `shared` issues whose `projects` field names it, as `muspel list -p <project>` does. Outside a linked
checkout, the list holds every project, and a message says so.

Each working directory is looked up once per session, so only the first listing waits for the lookup. If you
link a checkout to another project while Neovim runs, restart Neovim to see it. A checkout that was not linked is
looked up again on the next listing, so linking it takes effect at once.

`:MuspelList! [args]` lists every project.

The arguments go to `muspel list` unchanged, so `:MuspelList --status blocked` shows the blocked notes of your
project, and `:MuspelList --status draft` its drafts: issues without a type or a full score. An argument that names a project, such as `-p api`, takes the place of the lookup.

Each line shows the columns of the `muspel list` table: ref, type, status, plan, days left to the due date,
priority and title. An empty cell shows `-`, and `9^` is a priority raised to 9 by an issue that waits for this
one:

```
api:3  epic     open     -        +45d  8   Checkout rework
api:1  feature  open     next     -     5   Add retries
api:2  bug      open     now      +12d  9^  Fix login
api:9  -        draft    backlog  -     -   Retry on timeouts
```

When a listed note has upstream links, an upstream column comes before the title. It shows the first link as
`owner/repo#N` for GitHub and Bitbucket, the key for Jira, then `+N` when N more links follow:

```
api:1  feature  open     next     -     5   acme/api#12  Add retries
api:2  bug      open     now      +12d  9^  API-18 +1    Fix login
api:9  -        draft    backlog  -     -   -            Retry on timeouts
```

In the quickfix list, Enter opens the note. In Telescope, the preview shows the note, Tab marks several notes, and
`<C-s>` sends the marked notes, or the one under the cursor.

`:MuspelCheck` runs `muspel forge --check` and puts each warning and error in the quickfix list, at the note it is
about. It uses the quickfix list whichever picker is set, because findings are something to work through.

`:MuspelSend` pastes the refs of notes into the hand-off pane. In the quickfix window of a `:MuspelList`, it sends
the line under the cursor, or every line of a visual selection. In a note's buffer, it sends that note. The text is
the refs joined by spaces, `api:1 api:2`, unless `format` builds another:

```lua
format = function(refs)
    return "Work on " .. table.concat(refs, " ")
end
```

## Hand-off

Hand-off is off until you set `handoff`. With it off, `:MuspelSend` says so and sends nothing.

The `tmux` provider pastes into a tmux pane. `target` names the pane in any form `tmux -t` takes; the default `!`
is the pane you were in last. The text arrives as one bracketed paste, so it lands in the agent's prompt without
being submitted. Set `auto_enter = true` to press Enter after it.

```lua
handoff = { provider = "tmux", target = "{right}", auto_enter = false }
```

The plugin sends refs, not file contents. Any agent that knows muspel, and a plain shell, can act on a ref.

## Development

```sh
make test                                 # all tests, headless
make test-file FILE=tests/test_cli.lua    # one file
make format                               # stylua
```

The tests use [mini.test](https://github.com/nvim-mini/mini.nvim), which `make` clones into `.deps/`, written in
busted style (`describe`, `it`, `before_each`) so they carry over to busted. Command tests drive a child Neovim
against stand-ins for `muspel` and `tmux` in `tests/fixtures/bin`.
