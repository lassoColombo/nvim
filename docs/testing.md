# nvim: testing

How to try a change without touching the user's running Neovim, its sessions
or its config.

## Formatting

stylua reads `.stylua.toml` from the working directory only, so run it from
the repo root. Run from a subdirectory, it formats with its defaults (4
spaces, 80 columns) and breaks lines that the root pass will not rejoin.
stylua comes from Mason and is not on `PATH` outside Neovim:

```nu
^~/.local/share/nvim/mason/bin/stylua --check .
```

## Loading a worktree's config

Neovim reads its config from `$XDG_CONFIG_HOME/nvim`. To load a worktree
instead of `~/.config/nvim`, point `XDG_CONFIG_HOME` at a scratch directory
holding an `nvim` symlink to the worktree. The data dir stays the user's, so
the installed plugins and Mason tools are found. mise reads its global config
from `XDG_CONFIG_HOME` too: outside the home directory, where it would still
find `~/.config/mise/config.toml` as the home's own config, the `nvim` shim
then fails with "No version is set for shim: nvim". `MISE_GLOBAL_CONFIG_FILE`
points it back at the real one.

```nu
mkdir <scratch>/xdg
^ln -s <worktree> <scratch>/xdg/nvim
with-env {XDG_CONFIG_HOME: '<scratch>/xdg', MISE_GLOBAL_CONFIG_FILE: '~/.config/mise/config.toml'} {
  ^nvim --headless +qa | complete
}
```

A config error at startup does not change the exit code, which stays 0: the
error is on stderr, so a clean start is an empty stderr. Only what loads at
startup is checked. A lazy plugin loads only when its trigger fires, so open a
file of its filetype or run one of its commands to try it.

To read state, run a Lua script after startup with
`-c 'luafile <script>'`. It writes its findings with `io.stdout:write` and
ends with `vim.cmd 'qa!'`. For example, `vim.fn.maparg('H', 'n', false, true)`
after `MiniFiles.open()` shows which map owns `H` in the explorer. The script
runs before `VeryLazy` fires, so a plugin on that event (gitsigns) needs
`require('lazy').load { plugins = { '<name>' } }` first.

A headless Neovim has no screen: windows never scroll and nothing is drawn, so
whatever depends on the view (treesitter-context, folds, floats placed on
redraw) is checked in a real terminal instead. Run nvim in a detached tmux
session, send keys and read the screen with `tmux capture-pane -p`.

Headless runs share the user's data dir. The sessions module writes a session
on exit only when one is active, which a headless run never has.
mason-tool-installer installs any missing tool there on startup, and a
headless run that quits during the install aborts it. The aborted package
keeps its directory, so Mason counts it as installed and never installs it
again. Find such packages with `nvim --clean --headless -l <script>`, which
loads Mason alone and prints every executable an installed package lacks:

```lua
vim.opt.rtp:append(vim.fn.stdpath 'data' .. '/lazy/mason.nvim')
require('mason').setup()
local registry = require 'mason-registry'
for _, name in ipairs(registry.get_installed_package_names()) do
  for exe in pairs(registry.get_package(name).spec.bin or {}) do
    if vim.fn.executable(exe) == 0 then
      io.stdout:write(name .. ' is missing ' .. exe .. '\n')
    end
  end
end
```

If a package is broken, the user reinstalls it with `:MasonInstall --force
<name>`.

To install, update or remove packages without the user's Neovim, use the same
Mason-only script and wait for each operation's callback before quitting.
Nothing else is loaded, so mason-tool-installer cannot start an install of its
own that the exit would abort:

```lua
local pkg = registry.get_package '<name>'
local done = false
pkg:install({ version = pkg:get_latest_version() }, function(ok, err) done = true end)
vim.wait(600000, function() return done end, 500)
```

`pkg:uninstall({}, callback)` removes one the same way. A pypi package builds
its venv on the `python3` first on `PATH`.

## The sqls setup

Test `after/lsp/sqls.lua` headless with `nvim --headless --clean -l <script>`.
`--clean` skips the config, so the script puts the worktree on the
runtimepath itself (the worktree first, its `after/` last, where
`after/lsp/sqls.lua` is found) and Mason's `bin` on `PATH`. Set `XDG_CONFIG_HOME` to a
fixture directory, so a bare sqls never reads the real
`~/.config/sqls/config.yml`. Give files outside the queries dir their own
`config.yml` marker directory, or `vim.lsp` reuses the client whose root is
nil. `client.config.cmd` is a function, so record the argv by wrapping
`vim.lsp.rpc.start`.
