# nvim: architecture

The user's Neovim configuration: Neovim 0.13, lazy.nvim as the plugin manager,
written entirely in Lua.

This file says what runs and why; the code says how. `testing.md` says how to
try a change without touching the running editor.

## Principles

Every change follows these.

- **Neovim first, plugins second.** What Neovim does on its own is used as it
  is: `vim.lsp.config` and `vim.lsp.enable` for the servers, `vim.diagnostic`
  for diagnostics, `winborder` for float borders, the treesitter `foldexpr` for
  folds, `:mksession` for sessions. A plugin replaces a builtin only where it
  does clearly more, and the section below that describes it says what more.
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
- **The default shell.** Neovim runs commands with `$SHELL` (zsh), and calls
  nu by name only where a command needs it. nu as `'shell'` is rejected: it
  would load the whole interactive config for every shell command,
  regenerating the completion inits and reaching the zellij bootstrap each
  time.

## Startup and loading

`init.lua` loads the core modules (`opts`, `keys`, `aucmds`), sets up the
personal module `sessions`, bootstraps lazy.nvim and calls
`require('lazy').setup 'plugs'`. lazy then imports every
`lua/plugs/<name>.lua` and every `lua/plugs/<name>/init.lua`.

The core files hold what belongs to Neovim itself:

| File | Holds |
|------|-------|
| `lua/opts.lua` | Options, disabled builtin plugins and providers, `vim.diagnostic.config` |
| `lua/keys.lua` | Core maps: windows, quickfix, clipboard, diagnostics, LSP, toggles of core options, treesitter inspection |
| `lua/aucmds.lua` | Yank and paste highlight, `q` to close helper windows, LSP document highlight |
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
- **mason-tool-installer**: it installs whatever tool is missing on
  `VimEnter`.

## LSP and Mason

Servers are enabled by name in the `vim.lsp.enable { ... }` list in
`lua/plugs/lsp.lua` and run on nvim-lspconfig's defaults. A server that needs
settings gets `after/lsp/<name>.lua`, which returns a `vim.lsp.Config` table
that Neovim merges into the server's config. The files live in `after/`
because lazy puts the plugins after the config dir on the runtimepath: a
top-level `lsp/<name>.lua` would lose to nvim-lspconfig's own
`lsp/<name>.lua` on shared keys.

- **rust_analyzer** is not installed by Mason. It comes from
  rustup's `rust-analyzer` component through the `~/.cargo/bin` proxy, which
  picks the version from the project's `rust-toolchain.toml`: a server that
  does not match the project's toolchain gives wrong results. Its diagnostics
  come from clippy, which adds idiom lints to the compiler's errors. Its inlay
  hints are generous because they stay off until the inlay-hint toggle.
- **gopls**, and dlv for debugging, are not installed by Mason either. They
  come from `~/.config/mise/config.toml`, which builds them with mise's Go: a
  Go tool type-checks with the Go it was built with, so it misses the language
  changes of a newer Go, and Mason builds with whatever Go is on PATH at
  install and never rebuilds. golangci-lint stays in Mason because it ships
  prebuilt; it has the same limit, and refuses the modules of a newer Go
  outright, so it must be updated when Go moves to a new minor.
- **pyright** leaves organising imports to ruff, which also runs as a server
  and as the formatter, so only one tool rewrites imports.
- **ts_ls** loads `@vue/typescript-plugin` from inside Mason's
  `vue-language-server` package, so the TypeScript in `.vue` files is served.
  The two packages have to stay installed together.
- **Node servers.** Mason's npm packages start with `#!/usr/bin/env node`, so
  they run on the Node that mise picks for the directory nvim started in, not
  on the global one. typescript-language-server 6 declares Node 22.22.2 or
  newer but does not enforce it, and it runs on the 22.14.0 that
  `orville-frontend` pins; a project on an older major may not be served.
- **bashls** lints with shellcheck, which Mason installs beside it: without
  it the server reports nothing. shfmt is left out, so shell scripts are not
  reformatted on save.
- **tombi** serves TOML in place of taplo, which is no longer maintained and
  fails to fetch the schema catalog. It also formats on save, with the user
  config in `~/.config/tombi/config.toml`: tombi's defaults would turn every
  `'…'` string into `"…"` and sort keys where a schema asks for it (the
  dependencies of a `Cargo.toml`), rewriting files on save.
- **Kubernetes manifests** get yamlls's Kubernetes schema (its default
  version, the minor of the clusters) and, through its CRD store, the schemas
  of custom resources. yamlls applies it only to files a glob matches, and the
  manifests follow no naming pattern, so `after/lsp/yamlls.lua` adds each
  buffer with a top-level `apiVersion:` and `kind:` to the `kubernetes` list
  when yamlls attaches. A file that gains them later gets the schema only
  once reopened. Helm templates are left out: their `{{ }}` is not YAML.
- **Helm charts** are not detected by Neovim, which reads their templates as
  yaml and drowns them in syntax errors. `ftdetect/helm.lua` gives files under
  a chart's `templates/` (a `Chart.yaml` above them) the `helm` filetype and
  the `values*.yaml` beside `Chart.yaml` `yaml.helm-values`. helm_ls serves
  both, running yamlls on the rendered YAML; treesitter parses templates with
  the `helm` dialect of go-template. A template that switches its `kind` with
  `{{ if }}` gets schema warnings for the branch the schema does not match.
- **ansiblels** takes `ansible` and its Python from ansible-lint's Mason venv,
  since no Ansible is installed elsewhere: without them module hover is empty
  and completion offers only task keywords. The ansible-core there is the one
  ansible-lint depends on, so it moves when ansible-lint is updated.
- **Compose files** are served by yamlls, whose schemastore schemas validate,
  complete and document them. The Docker Compose language server is not used:
  it adds only links from image names to Docker Hub, and needs a filetype of
  its own (`yaml.docker-compose`).

The web stack (ts, vue, html, css, emmet and their snippets), jdtls,
terraformls, the Ansible setup and the DAP stack stay even when they look
idle: some are used rarely, others for work.

**Mason.** Each file declares the Mason tools its plugin uses with a fragment:

```lua
{ 'WhoIsSethDaniel/mason-tool-installer.nvim', opts_extend = { 'ensure_installed' }, opts = { ensure_installed = { ... } } }
```

Every fragment needs its own `opts_extend`: lazy merges fragments in import
order and only sees the `opts_extend` of the fragments merged so far, so
without it a later list replaces an earlier one.

mason-tool-installer installs what is missing and never updates what is
installed: updates are a manual `:MasonUpdate`, then `:Mason` and `U`. The
pypi packages (ansible-lint, sqlfmt, debugpy) each carry a venv bound to the
exact Python that built it, `installs/python/3.15.3` rather than mise's `3.15`
link, since Mason resolves the link. A `mise prune` after a Python upgrade
removes that Python and breaks them; `:MasonInstall --force <name>` rebuilds
the venv on the current one.

**Linters.** Neovim runs no command-line linters on its own, so each linter
runs behind a language server: ansible-lint inside ansiblels, golangci-lint
through `golangci_lint_ls`. A plugin that turns any command into diagnostics
(none-ls) is rejected: it would stay for one linter. `golangci_lint_ls` runs
lspconfig's command, which does not pass `--fix=false`, so a repo whose
`.golangci.yml` turns fixes on gets them applied on every lint.

**Diagnostics.** `virtual_lines` stays off: on the current line it repeats the
virtual text.

## Completion and snippets

nvim-cmp replaces Neovim's `vim.lsp.completion`, which completes only from
language servers. cmp adds snippets, paths, buffer words and the command
line. It loads on `CmdlineEnter` as well as `InsertEnter`, so `:` completion
works before the first insert. The LuaSnip keys (`<C-j>`, `<C-k>`, `<C-h>`,
`<C-l>`) call `fallback()` outside a snippet, so the key keeps its normal
insert-mode behaviour.

CSS classes and ids in html, vue and stylesheets come from nvim-html-css, an
in-process language server (`html-css-lsp`) that cmp reaches through
`nvim_lsp`. It loads at startup: loaded with cmp on the first insert, it never
attached to the buffer that triggered the load.

Snippets are hand-written in `lua/plugs/cmp/snippets/` and loaded by LuaSnip's
Lua loader: `<ft>.lua` or `<ft>/*.lua`, where `<ft>` is the Neovim filetype
(`python`, `nu`, `typescript`, ...). Each file returns a list of snippet
definitions built with the helpers in `lua/plugs/cmp/snippet_utils.lua`.

Variants that differ only by a keyword share one trigger, and a choice node
picks the keyword: in Rust's `func`, `<C-h>` cycles `pub` and `async` and
`<C-l>` lists them; in html's `h`, the same keys pick the level. A variant with a different shape keeps its own
trigger (`func-method`, `func-typed`). Python's `func` and `func-async` stay
apart for that reason: `func` defaults to `*args, **kwargs` and has no return
annotation.

Snippets valid in both JavaScript and TypeScript live in `javascript/`, typed
ones in `typescript/`, so `.js` and `.jsx` files never get TypeScript-only
syntax. `filetype_extend` gives typescript and both react filetypes the
`javascript/` set, and typescriptreact the `typescript/` set too. It is not
transitive, which is why typescriptreact names both, and it must run before
`lazy_load` resolves the current buffer.

## Formatting

conform.nvim formats on save, with the LSP as the fallback. It replaces
`vim.lsp.buf.format`, which reaches only language servers, while most
formatters here (stylua, prettier, goimports, sqlfmt) are command-line tools.
The format-on-save toggle flips a local flag in `lua/plugs/format.lua`. Files
under `node_modules/` and `venv/` are never formatted on save, since they are
someone else's code. Java is not formatted on save either, only with
`<leader>f`: its only formatter is jdtls's default Eclipse profile, which
wraps lines at 80 columns and rewraps Javadoc, so a save rewrites lines the
change never touched. Java indents by 4 (`ftplugin/java.lua`), and jdtls
formats with the buffer's indent.

golines wraps Go at 125 columns: its default of 100 puts one argument per
line, which is too aggressive. ruff comes with the language servers, and
rustfmt and `terraform fmt` with their toolchains, so they match the
project's version. Mason installs the other formatters.

## Treesitter

nvim-treesitter runs on its `main` branch, a rewrite: upstream keeps `master`
locked, for Neovim 0.11 only. On `main` the plugin installs parsers and
queries but enables nothing, so a `FileType` autocmd starts treesitter
highlighting and indent on every buffer whose language has a parser. The
parsers come from an explicit list; anything else is installed on demand with
`:TSInstall`.

A parser that nvim-treesitter drops from its registry stays installed: its
`.so` and revision file remain under `site/`, its queries become a broken
link, `:TSUninstall` skips it as unsupported, and every `:TSUpdate` reports
"Parser not available". Such a parser is removed by hand from
`site/parser`, `site/queries` and `site/parser-info`.

nvim-treesitter-context, which shows the enclosing blocks at the top of the
window, is attached only to yaml and json. This is an experiment, not a
decision.

## Keys

`<leader>` is Space. Where a map lives follows the one-plugin-one-file
principle:

- A plugin's global maps go in its spec's `keys` field.
- Buffer-local maps go in an `on_attach` or a ftplugin.
- Core maps go in `lua/keys.lua`. The LSP maps are global: they act on
  whatever client is attached.
- A personal module's maps go in its `setup()`.

The families:

| Prefix | For |
|--------|-----|
| `<leader>` + letter | LSP actions, diagnostics, format, explorer, write, quickfix |
| `<leader>g` | git |
| `\` | telescope pickers |
| `<leader><leader>` | filetype and module actions |
| `<leader><leader><leader>` | toggles |
| `F1` to `F12` | the debugger, in the classic F-key layout |

The LSP and diagnostics queries have two keys on purpose: `<leader>r` sends
the references to the quickfix list, where `]q` walks them after the window is
closed, and `\r` opens a picker that filters them. The same holds for `t`,
`T`, `i`, `s`, `S`, `d` and `D`. The most used pickers also have a Ctrl key
beside their `\` one (`<C-f>` and `\f`, `<C-s>` and `\F`, `<C-b>` and `\b`,
`\\` and `\g`): Ctrl for speed, `\` so that every picker sits under one
prefix.

Every toggle reports its new state through `require 'toggle'`: INFO when the
thing turns on, WARN when it turns off.

`<leader>w` runs `:update`, not `:w`. `:update` writes only a modified buffer,
so a needless write does not bump the file's mtime and make the other Neovim
instances reload it (see Editing).

## UI and colours

The colorscheme is catppuccin's frappe flavour with its colours replaced by
the Rosé Pine palette, the user's palette everywhere. The palette sits in
`lua/plugs/colorscheme.lua` between the `tinty:start` and `tinty:end` markers,
where tinty writes it, so a hand edit there does not last.
`highlight_overrides` then gives the syntax the same roles as Rosé Pine and
the nushell theme: gold strings, bright pine keywords and iris numbers.
catppuccin's green stays pine, so diffs keep their colour.

catppuccin's integrations are listed by hand, with `auto_integrations` off.
Auto-detection calls `vim.pack.get`, which creates an empty
`site/pack/core` that lazy's health check reports as another package manager.
A new plugin with a catppuccin integration needs its entry in the list.

The background and the floats are transparent, so the terminal's background
shows through. Floats therefore need borders: `winborder = 'rounded'`, or
hover and signature text would sit directly on the code. The overrides also
fix what transparency breaks. Menu selections move to `surface1`, because
`surface0` on a transparent float is almost invisible, and the statusline's
filename section moves to `surface0`, because catppuccin's `mantle` looks
like a hole in the background.

mini.statusline replaces the default statusline, which shows neither the mode
nor git. mini.notify replaces `vim.notify`, which writes to the message line,
with floats that close on their own; it also takes over the LSP progress that
the default statusline showed. Its `winblend` is 0, because the default blends
the transparent float into a dark band over the cursor line. mini.icons serves telescope and codediff through a mock of
nvim-web-devicons, so there is one icon set.

## Editing

mini.files replaces netrw, which is disabled: it edits the file system as a
buffer. In it, `H` has one meaning, the dotfiles toggle; mini.files' own `H`
is turned off. mini.ai adds treesitter-based objects (function, class, block)
and function calls to Neovim's text objects. mini.surround keeps its default
`s` prefix (`sa`, `sd`, `sr`, `sf`, `sh`) and turns `s` itself off; `cl` does
what `s` did. A `g` prefix was rejected: `gr` waits on Neovim's `gr*` LSP maps
and loses the `t` and `i` surroundings to `grt` and `gri`, and `ga` and `gd`
hide Vim's own. nvim-bqf adds a preview to the
quickfix window, which has none.

Files changed on disk, by another Neovim instance or any other program, are
left to `'autoread'`. Neovim watches each file buffer with an OS file watcher
and runs `:checktime` on it 100 ms after a change: an unmodified buffer
reloads silently, a modified one asks with the W12 prompt. A personal module
that polled `:checktime` on a timer, reported every reload and offered a diff
in the conflict prompt is rejected: the watcher made the polling redundant,
and the rest did not earn its code. The W12 prompt also appears in insert mode
and takes the next typed key as its answer, so typing a word that starts with
`l` reloads the file and drops the unsaved changes; one `u` brings them back.

## Git

Neovim has no git integration. gitsigns owns the gutter, hunk staging and
blame. Its hunk moves are `]h` and `[h`, so `]c` and `[c` stay class moves. In
a diff window they move between diff changes, and a core map in `keys.lua`
does the same in buffers gitsigns is not attached to.

codediff shows full diffs, because it refreshes its file list and panes as
files change on disk, new files included. diffview is rejected: it reloads its
list only when the git index changes. `<leader>gB` diffs against the base that
`worktree start` records for the branch in git config
(`branch.<name>.worktree-base`), so it works only on branches made by
`worktree start`. A long-lived branch piles up commits, and the last few are
often what matters: `<leader>gH` opens codediff's history from that base, each
commit diffed against its parent, and `<leader>gL` lists the branch's commits
with their hash, age and subject, each row saying how many commits the diff
will hold, and diffs from the chosen one up to `HEAD`. The list shows what each
choice covers because a bare count, `3<leader>gL`, makes the user count commits
in their head. The diff keys replace the view open in the tab, because
`:CodeDiff` without arguments inside a CodeDiff tab closes it.

## Debugging

nvim-dap with dap-ui and the Go and Python adapters. Python debugging runs two
processes. The adapter, which speaks DAP to Neovim, is Mason's
`debugpy-adapter`, with debugpy in Mason's own venv. The debuggee runs on the
python that dap-python's `resolve_python` returns, which venv-selector replaces
on every activation; without a selection, dap-python finds `$VIRTUAL_ENV` or a
`.venv` itself. The debuggee needs no debugpy of its own, so project venvs stay
untouched. Running the adapter on the project's python is rejected: it would
fix the adapter's python at the first load and need debugpy in every venv.

## Languages

- **Markdown.** `<leader><leader>C` generates the `# Commands` section of a
  Nushell module's README. It runs `nu -l -c`, because only the login config
  puts the module on `NU_LIB_DIRS`.
- **Python.** venv-selector picks the venv pyright analyses.
- **Ansible.** Neovim cannot tell Ansible yaml from plain yaml, so
  `ftdetect/yaml.ansible.lua` gives yaml files in Ansible directories the
  `yaml.ansible` filetype, which starts ansiblels.

## Personal modules

These are plain Lua modules in `lua/`, not lazy specs, and each `setup()`
creates its own keymaps.

- **sessions** keeps one `:mksession` file per working directory. On exit it
  updates only a session that is active (resumed or written in this run), so
  a quick `nvim file`, a commit message or a `kubectl edit` cannot replace the
  project's session.
- **kubectl** sends the visual selection, or the whole buffer, to
  `kubectl apply`, `replace` or `delete` on stdin, so what is applied is what
  is on screen, saved or not. Its maps are buffer-local in
  `ftplugin/yaml.lua` and load the module on first use.

## sqls and usql

`after/lsp/sqls.lua` makes sqls follow the `usql` Nushell module's queries
dir. A buffer under `<queries>/<folder>/` gets its own server, with the folder
as its root, started on exactly one connection: the folder's, or else
`$USQL_CONNECTION`. The sqls config is rendered from `usql -X -c '\cset'`
right before the server starts, into a 0600 file under Neovim's cache dir.
Anywhere else, or when something fails, sqls starts bare on its own config,
with a warning when a connection was asked for.

## To review

These parts work, but their design is not ratified and will be reviewed.

- The usql integration in `after/lsp/sqls.lua`.

## Open

- The treesitter text objects in `lua/plugs/treesitter_textobjects.lua` map `na` and `la`
  in visual and operator-pending mode, so `l` and `n` wait `timeoutlen`, and
  they collide with mini.indentscope and mini.ai. The direction is one
  provider.
- jdtls stays at 1.60.0: Mason's registry points 1.64.0 at a snapshot
  download.eclipse.org removed (mason-registry PRs #18478 and #18482). Once
  either is merged, update with `:MasonUpdate`, then `U` in `:Mason`.
- `<leader>gB`, `gH` and `gL` take the branch's base as `worktree start`
  recorded it, the local branch, while zellij's ai mode diffs against the base
  on origin, as `worktree list` does: with a local base behind origin's the
  two show different diffs.
