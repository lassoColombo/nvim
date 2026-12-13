# nvim: architecture

The user's Neovim configuration: Neovim 0.12, lazy.nvim as the plugin manager,
written entirely in Lua.

This file says what runs and why; the code says how. `testing.md` says how to
try a change without touching the running editor.

## Principles

Every change follows these.

- **Neovim first, plugins second.** What Neovim does on its own is used as it
  is: `vim.lsp.config` and `vim.lsp.enable` for the servers, `vim.diagnostic`
  for diagnostics, `winborder` for float borders, the treesitter `foldexpr` for
  folds. A plugin earns its place only where Neovim has nothing.
- **Only what differs from the defaults.** A setting that restates a default
  is removed. Every line left in a config is a deliberate change, so reading
  it tells what was changed.
- **One plugin, one file or one directory.** Everything about a plugin lives
  in its file under `lua/plugs/`: the spec, its keys, its helpers and the
  Mason tools it needs. Deleting the file deletes the plugin, with nothing
  left behind elsewhere. A plugin with a short config gets a file; one whose
  config grows long or complex gets a directory, whose `init.lua` is the spec.
  A plugin that only serves another one (a cmp source, LuaSnip, dap-ui,
  plenary) is declared in that plugin's `dependencies` and lives in its file.
  Several files still hold more than one plugin; splitting them is in Open.
- **The default shell.** Neovim runs commands with `$SHELL` (zsh). nushell is
  called by name only where a command needs it. Using nu as `'shell'` loaded
  the whole interactive config for every shell command, which regenerated the
  completion inits and reached the zellij bootstrap each time.

## Startup and loading

`init.lua` loads the core modules (`opts`, `keys`, `aucmds`), sets up the
personal modules (`filewatch`, `sessions`), bootstraps lazy.nvim and calls
`require('lazy').setup 'plugs'`. lazy then imports every
`lua/plugs/<name>.lua` and every `lua/plugs/<name>/init.lua`.

The core files hold what belongs to Neovim itself:

| File | Holds |
|------|-------|
| `lua/opts.lua` | Options, disabled builtin plugins and providers, `vim.diagnostic.config` |
| `lua/keys.lua` | Core maps: windows, quickfix, clipboard, diagnostics, LSP, toggles of core options, treesitter inspection |
| `lua/aucmds.lua` | Yank highlight, `q` to close helper windows, LSP document highlight |
| `lua/toggle.lua` | The one function every toggle reports its new state through |

Plugins load lazily, on `event`, `cmd`, `ft` or `keys`. A spec with `keys` is
lazy by itself, so a plugin that must run at startup also sets `lazy = false`.
These do, each for a reason:

- **mini.nvim**: the statusline and the default explorer (`nvim <dir>`) are
  needed before anything else.
- **telescope**: when `nvim <dir>` opens mini.files at startup, mini.files
  snapshots `vim.ui.select` and restores it on close. If telescope loaded
  later, that restore would undo telescope-ui-select's override.
- **sqls.nvim**: its `lsp/sqls.lua` adds the `on_attach` that creates the
  `:Sqls*` commands, and `vim.lsp` caches every enabled server's config the
  first time any buffer gets a filetype. The plugin must be on the runtimepath
  before that.
- **nvim-treesitter**: it installs the missing parsers and attaches to every
  buffer from the start.
- **catppuccin**: the colorscheme, with `priority = 1000` so it loads first.
- **mason-tool-installer**: it installs whatever is missing on `VimEnter`.

## LSP and Mason

Servers are enabled by name in the `vim.lsp.enable { ... }` list in
`lua/plugs/lsp.lua` and run on nvim-lspconfig's defaults. Every server gets
nvim-cmp's capabilities through `vim.lsp.config('*', ...)`.

A server that needs settings gets `after/lsp/<name>.lua`, which returns a
`vim.lsp.Config` table that Neovim merges into the server's config. The files
live in `after/` because lazy puts the plugins after the config dir on the
runtimepath: a top-level `lsp/<name>.lua` would lose to nvim-lspconfig's own
`lsp/<name>.lua` on shared keys.

The servers with settings:

- **rust_analyzer** runs clippy instead of `cargo check` and turns on rustc's
  style lints. Its inlay hints are generous because they stay off until the
  inlay-hint toggle. It is the only server not installed by Mason: it comes
  from rustup's `rust-analyzer` component through the `~/.cargo/bin` proxy,
  which picks the version from the project's `rust-toolchain.toml`. A server
  that does not match the project's toolchain gives wrong results.
- **pyright** checks in `basic` mode across the whole workspace and leaves
  organising imports to ruff, which runs as a second server and as the
  formatter.
- **jsonls** and **yamlls** take their schemas from schemastore.nvim, with the
  servers' own schema store download turned off.
- **ts_ls** loads `@vue/typescript-plugin` from Mason's
  `vue-language-server` package, so it also serves `.vue` files next to
  vue_ls.
- **emmet_language_server**, **jdtls**, **lua_ls** and **terraformls** set a
  few options each.
- **sqls** has its own section below.

The web stack (ts, vue, html, css, emmet and their snippets), jdtls,
terraformls and the Ansible setup stay even when they look idle: some are
used rarely, others for work.

**Mason.** mason-tool-installer installs every tool on startup. Each file
declares the tools its plugin uses with a fragment:

```lua
{ 'WhoIsSethDaniel/mason-tool-installer.nvim', opts_extend = { 'ensure_installed' }, opts = { ensure_installed = { ... } } }
```

`lsp.lua` declares the servers and linters, `format.lua` the formatters and
`dap.lua` the debug adapters. Removing a plugin's file removes its tools too.
Every fragment needs its own `opts_extend`: lazy merges fragments in import
order and only sees the `opts_extend` of the fragments merged so far, so
without it a later list replaces an earlier one.

**Linters.** ansible-lint runs inside ansiblels. golangci-lint runs through
none-ls, which exists only for it.

**lazydev** gives lua_ls the Neovim API and luv types when editing Lua.

## Diagnostics

`vim.diagnostic.config` in `opts.lua` sorts by severity, underlines only
errors and shows virtual text with the source when several sources are
present. `virtual_lines` stays off: on the current line it repeated the
virtual text. `<leader>d` and `<leader>D` send the buffer's or the
workspace's diagnostics to the quickfix list.

## Completion and snippets

nvim-cmp loads on `InsertEnter` and also on `CmdlineEnter`, so `:` completion
works before the first insert. Its sources, by priority, are lazydev, the LSP,
LuaSnip, signature help, html-css, paths and the buffer. `<C-y>` confirms.

LuaSnip's keys are `<C-j>` and `<C-k>` to jump forward and back, `<C-h>` to
cycle a choice and `<C-l>` to pick a choice from a list. Each calls
`fallback()` outside a snippet, so the key keeps its normal insert-mode
behaviour.

Snippets are hand-written in `lua/plugs/cmp/snippets/` and loaded by LuaSnip's
Lua loader: `<ft>.lua` or `<ft>/*.lua`, where `<ft>` is the Neovim filetype
(`python`, `nu`, `typescript`, ...). Each file returns a list of snippet
definitions built with the helpers in `lua/plugs/cmp/snippet_utils.lua`.

Snippets valid in both JavaScript and TypeScript live in `javascript/`, typed
ones in `typescript/`, so `.js` and `.jsx` files never get TypeScript-only
syntax. `filetype_extend` gives typescript and both react filetypes the
`javascript/` set, and typescriptreact the `typescript/` set too. It is not
transitive, which is why typescriptreact names both, and it must run before
`lazy_load` resolves the current buffer.

## Formatting

conform.nvim formats on save, with a per-filetype formatter list in
`lua/plugs/format.lua` and the LSP as the fallback. `<leader>f` formats the
buffer, or the selection in visual mode. `<leader><leader><leader>f` flips a
local flag in that file that turns format on save off and on. Files under
`node_modules/` and `venv/` are never formatted on save.

- **golines** wraps Go at 125 columns. Its default of 100 columns put one
  argument per line, which was too aggressive.
- **sqlfmt** formats SQL at 80 columns. sql-formatter, the alternative, was
  poorly supported.
- ruff comes with the language servers, and rustfmt and `terraform fmt` with
  their toolchains. Mason installs the other formatters.

## Treesitter

nvim-treesitter runs on its `main` branch. It installs the parsers in an
explicit list, and anything else is installed on demand with `:TSInstall`.

A `FileType` autocmd starts treesitter highlighting and treesitter indent on
every buffer whose language has a parser. Folds use Neovim's treesitter
`foldexpr` and start open. yaml folds by indent instead, with the levels
deeper than 2 closed (`ftplugin/yaml.lua`).

- **nvim-treesitter-context** shows the enclosing blocks at the top of the
  window. It is currently attached only to yaml and json; this is an
  experiment, not a decision.
- **nvim-treesitter-textobjects** adds `a`/`i` select maps for assignments,
  attributes, blocks, calls, classes, comments, conditionals, functions,
  loops and parameters, and `]`/`[` moves between them.
- **nvim-ts-autotag** closes and renames HTML tags, in Vue files too.

## Keys

`<leader>` is Space. Where a map lives depends on what it acts on:

- A plugin's global maps go in its spec's `keys` field.
- Buffer-local maps go in an `on_attach` or a ftplugin.
- Core maps (windows, diagnostics, LSP, core option toggles) go in
  `lua/keys.lua`. The LSP maps are global: they act on whatever client is
  attached.
- A personal module's maps go in its `setup()`.

The families:

| Prefix | For |
|--------|-----|
| `<leader>` + letter | LSP actions, diagnostics, format, explorer, write, quickfix |
| `<leader>g` | git |
| `\` | telescope pickers (`<C-f>`, `<C-s>` and `<C-b>` repeat the most used ones) |
| `<leader><leader>` | filetype and module actions: sessions, kubectl, sqls, venv, markdown, Go tests |
| `<leader><leader><leader>` | toggles |
| `F1` to `F12` | the debugger, in the classic F-key layout |

Every toggle reports its new state through `require 'toggle'`: INFO when the
thing turns on, WARN when it turns off. which-key shows the pending keys with
no delay and names the groups.

`<leader>w` runs `:update`, not `:w`. `:update` writes only a modified buffer,
so a needless write does not bump the file's mtime and make the other Neovim
instances reload it (see filewatch).

## UI and colours

The colorscheme is catppuccin's frappe flavour with its colours replaced by
the Rosé Pine palette, the user's palette everywhere. The palette sits in
`lua/plugs/colorscheme.lua` between the `tinty:start` and `tinty:end`
markers, where tinty writes it, so a hand edit there does not last. `highlight_overrides`
then gives the syntax the same roles as Rosé Pine and the nushell theme: gold
strings, bright pine keywords and iris numbers. catppuccin's green stays pine,
so diffs keep their colour.

The background and the floats are transparent, so the terminal's background
shows through. Floats therefore need borders: `winborder = 'rounded'`, or
hover and signature text would sit directly on the code. The overrides also
fix what transparency breaks. Menu selections move to `surface1`, because
`surface0` on a transparent float is almost invisible, and the statusline's
filename section moves to `surface0`, because catppuccin's `mantle` looked
like a hole in the background.

From mini.nvim come the statusline (global, `laststatus = 3`, with the branch
and diff summary from gitsigns), the icons (with a mock of
nvim-web-devicons for telescope and codediff) and the notifications.
mini.notify replaces `vim.notify` and shows LSP progress; its `winblend` is 0,
because the default blended the transparent float into a dark band over the
cursor line. mini.hipatterns colours hex values in place.

## Editing

mini.nvim also provides the explorer (mini.files), text objects (mini.ai,
with treesitter-based function, class and block objects), surround
(mini.surround on `ga`, `gd` and `gr`), autopairs and the indent scope guide.

In mini.files, `H` toggles dotfiles and the choice survives closing the
explorer; mini.files' own `H` is turned off. `ya`, `yr`, `yh`, `yt`, `ye`
and `y~` yank the entry's path in different forms, and `yi` yanks an import
statement for Lua, Python and Go files.

nvim-bqf adds a preview to the quickfix window, for files under 100 KiB.

## Git

gitsigns owns the gutter, hunk staging and reset, inline preview and blame.
Hunk moves are `]h` and `[h`, so `]c` and `[c` stay class moves. In a diff
window `]h` and `[h` move between diff changes; a core map in `keys.lua` does
the same in buffers gitsigns is not attached to. `<leader>gf` puts every
changed and untracked file in the quickfix list.

codediff shows full diffs. It replaced diffview because it refreshes its file
list and panes as files change on disk, new files included, while diffview
reloaded its list only when the git index changed. `<leader>gv` shows the
uncommitted changes. `<leader>gB` shows the changes since the base that
`worktree start` recorded for the branch in git config
(`branch.<name>.worktree-base`). `<leader>gV` shows the file's history. The
first two replace the view open in the tab, because `:CodeDiff` without
arguments inside a CodeDiff tab closes it instead.

## Debugging

nvim-dap with dap-ui, which opens when a session starts and closes when it
ends. nvim-dap-go and nvim-dap-python set up the adapters; Python adds a
Django `manage.py` configuration. `<leader><leader>r` and `<leader><leader>t`
debug the Go test under the cursor and the last one. nvim-dap-virtual-text
shows values inline, and goto-breakpoints moves between breakpoints with
`]b` and `[b`. The DAP stack stays even when it looks idle.

## Languages

- **Markdown.** render-markdown renders in the buffer, nvim-toc writes a table
  of contents and live-preview shows the file in the browser. Markdown buffers
  wrap. `<leader><leader>C` generates the `# Commands` section of a Nushell
  module's README. It is the only place that runs `nu`, with `nu -l -c`,
  because only the login config puts the module on `NU_LIB_DIRS`.
- **Python.** venv-selector picks the venv for pyright and the debugger.
- **Ansible.** `ftdetect/yaml.ansible.lua` gives yaml files in Ansible
  directories the `yaml.ansible` filetype, which starts ansiblels.

## Personal modules

These are plain Lua modules in `lua/`, not lazy specs. `init.lua` calls
`setup()` on the first two, and each `setup()` creates its own keymaps.

- **filewatch** keeps buffers in sync when several Neovim instances edit the
  same repo. On its own, Neovim checks the file on disk only after a shell
  command, on `FocusGained` and on `:checktime`. Focus events are unreliable
  through a multiplexer, so a buffer could sit on stale content for hours and
  then overwrite the other instance's work on `:w`. filewatch runs
  `:checktime` on more events and on a timer, in normal mode only. It reports
  every reload, asks what to do when a modified buffer's file changed on disk
  (with a diff option), and warns when the file is already open in another
  running Neovim.
- **sessions** keeps one session per working directory under Neovim's data
  dir. On exit it updates only a session that is active (resumed or written
  in this run), so a quick `nvim file`, a commit message or a `kubectl edit`
  cannot replace the project's session. `<leader><leader>sm` lists the
  sessions in a buffer, and deleting lines and writing it deletes them.
- **kubectl** sends the visual selection, or the whole buffer, to
  `kubectl apply`, `replace` or `delete` on stdin. What is applied is what is
  on screen, saved or not. Its maps are buffer-local in `ftplugin/yaml.lua`
  and load the module on first use.

## sqls and usql

`after/lsp/sqls.lua` makes sqls follow the `usql` Nushell module's queries
dir. A buffer under `<queries>/<folder>/` gets its own server, with the folder
as its root, started on exactly one connection: the folder's, or else
`$USQL_CONNECTION`. The sqls config is rendered from `usql -X -c '\cset'`
right before the server starts, into a 0600 file under Neovim's cache dir.
Anywhere else, or when something fails, sqls starts bare on its own config,
with a warning when a connection was asked for. `<leader><leader>x` runs the
statement under the cursor or the selection.

## To review

These parts work, but their design is not ratified and will be reviewed.

- The usql integration in `after/lsp/sqls.lua`.

## Open

- Split `lua/plugs/` into one file or directory per plugin. `lsp.lua`,
  `git.lua`, `markdown.lua`, `treesitter.lua` and `dap.lua` hold several.
- Turn `lua/plugs/mini.lua` into a `lua/plugs/mini/` directory.
- The treesitter text objects in `lua/plugs/treesitter.lua` map `na` and `la`
  in visual and operator-pending mode, so `l` and `n` wait `timeoutlen`, and
  they collide with mini.indentscope and mini.ai. The direction is one
  provider. (Deferred by the user.)
- mini.surround's `gr` collides with Neovim's default `gr*` LSP maps.
- `lua/plugs/dap.lua` calls `dap-python.setup` with venv-selector's python,
  which freezes the adapter's python at first load and needs debugpy in every
  venv; `setup 'debugpy-adapter'` avoids both.
- none-ls is there only for golangci-lint; the `golangci_lint_ls` server could
  replace it.
- Telescope keys come in pairs, and the `\` LSP pickers duplicate the
  `<leader>` LSP maps in `lua/keys.lua`.
- Snippet families have near-duplicates (the `func` variants, `h1` to `h6`),
  and the `log-debug` choice list is duplicated in `go/utils.lua` and
  `python/utils.lua`. Collapsing them changes triggers.
- Treesitter parsers outside the explicit list are still installed.
