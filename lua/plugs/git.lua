-- Opens a CodeDiff view in place of the one in the current tab, so the diff
-- keys swap views. :CodeDiff without arguments inside a CodeDiff tab closes it
-- instead of opening the uncommitted changes.
local function replace_codediff_view(args)
  if require('codediff').get_session() then
    vim.cmd 'CodeDiff'
  end
  vim.cmd('CodeDiff ' .. args)
end

-- The base `worktree start` records for the current branch, or nil with an
-- error shown.
local function worktree_base()
  local branch = vim.trim(vim.fn.system { 'git', 'branch', '--show-current' })
  local base = vim.trim(vim.fn.system { 'git', 'config', 'branch.' .. branch .. '.worktree-base' })
  if vim.v.shell_error ~= 0 or base == '' then
    vim.notify(branch .. ' has no recorded worktree base: use :CodeDiff <ref>...', vim.log.levels.ERROR)
    return nil
  end
  return base
end

-- Lists the branch's commits, newest first, each row saying how many commits
-- the diff will hold, and opens the diff from the chosen one up to HEAD.
local function pick_recent_commits()
  local base = worktree_base()
  if not base then
    return
  end
  local lines = vim.fn.systemlist { 'git', 'log', '--format=%h%x09%cr%x09%s', base .. '..HEAD' }
  if vim.tbl_isempty(lines) then
    return vim.notify('No commits since ' .. base)
  end
  local commits = vim.tbl_map(function(line)
    local hash, age, subject = line:match '^(%S+)\t([^\t]*)\t(.*)$'
    return { hash = hash, age = age, subject = subject }
  end, lines)
  for index, commit in ipairs(commits) do
    commit.count = index
  end
  vim.ui.select(commits, {
    prompt = 'Diff up to HEAD, starting from',
    format_item = function(commit)
      local label = commit.count == 1 and 'the last commit' or ('the last ' .. commit.count .. ' commits')
      return string.format('%-18s %s  %-14s  %s', label, commit.hash, commit.age, commit.subject)
    end,
  }, function(commit)
    if commit then
      replace_codediff_view(commit.hash .. '~1 HEAD')
    end
  end)
end

return {
  {
    'lewis6991/gitsigns.nvim',
    event = 'VeryLazy',
    opts = {
      signs = {
        add = { text = '▎' },
        change = { text = '▎' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(bufnr)
        local gitsigns = require 'gitsigns'

        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        -- Navigation
        map('n', ']h', function()
          if vim.wo.diff then
            vim.cmd.normal { ']c', bang = true }
          else
            gitsigns.nav_hunk 'next'
          end
        end, { desc = 'Jump to next git [h]unk' })

        map('n', '[h', function()
          if vim.wo.diff then
            vim.cmd.normal { '[c', bang = true }
          else
            gitsigns.nav_hunk 'prev'
          end
        end, { desc = 'Jump to previous git [h]unk' })

        -- Actions
        -- visual mode
        map('v', '<leader>gs', function()
          gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'git [s]tage hunk' })
        map('v', '<leader>gr', function()
          gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'git [r]eset hunk' })
        -- normal mode
        map('n', '<leader>gs', gitsigns.stage_hunk, { desc = 'git [s]tage hunk' })
        map('n', '<leader>gr', gitsigns.reset_hunk, { desc = 'git [r]eset hunk' })
        map('n', '<leader>gS', gitsigns.stage_buffer, { desc = 'git [S]tage buffer' })
        map('n', '<leader>gR', gitsigns.reset_buffer, { desc = 'git [R]eset buffer' })
        map('n', '<leader>gp', gitsigns.preview_hunk, { desc = 'git [p]review hunk' })
        map('n', '<leader>gb', gitsigns.blame_line, { desc = 'git [b]lame line' })
        map('n', '<leader>gd', gitsigns.diffthis, { desc = 'git [d]iff against index' })

        -- Quickfix
        map('n', '<leader>gh', function()
          gitsigns.setqflist 'all'
        end, { desc = 'git all [h]unks -> quickfix' })

        map('n', '<leader>gf', function()
          -- run both from the repo root, so both print root-relative paths, and anchor them there
          local root = vim.b[bufnr].gitsigns_status_dict.root
          local files = vim.fn.systemlist { 'git', '-C', root, 'diff', '--name-only', 'HEAD' }
          vim.list_extend(files, vim.fn.systemlist { 'git', '-C', root, 'ls-files', '--others', '--exclude-standard' })
          if vim.tbl_isempty(files) then
            return vim.notify 'No changed files'
          end
          vim.fn.setqflist(vim.tbl_map(function(f)
            return { filename = vim.fs.joinpath(root, f), lnum = 1 }
          end, files))
          vim.cmd.copen()
        end, { desc = 'git changed [f]iles -> quickfix' })

        map('n', '<leader>gD', function()
          gitsigns.diffthis '@'
        end, { desc = 'git [D]iff against last commit' })
        -- Toggles
        map('n', '<leader><leader><leader>b', function()
          require 'toggle'('blame line', gitsigns.toggle_current_line_blame())
        end, { desc = '[T]oggle git show [b]lame line' })
        map('n', '<leader>gP', gitsigns.preview_hunk_inline, { desc = 'git [P]review hunk inline' })

        -- Text object
        map({ 'o', 'x' }, 'gh', gitsigns.select_hunk, { desc = 'Hunk range textobject' })
      end,
    },
  },
  {
    -- refreshes by itself as files change on disk, which diffview did not
    'esmuellert/codediff.nvim',
    cmd = 'CodeDiff',
    keys = {
      {
        '<leader>gv',
        function()
          replace_codediff_view ''
        end,
        desc = 'git [v]iew diff (uncommitted)',
      },
      {
        '<leader>gB',
        function()
          local base = worktree_base()
          if base then
            replace_codediff_view(base .. '...')
          end
        end,
        desc = 'git diff against the branch [B]ase',
      },
      {
        '<leader>gH',
        function()
          local base = worktree_base()
          if base then
            replace_codediff_view('history ' .. base .. '..HEAD')
          end
        end,
        desc = 'git [H]istory of the branch, commit by commit',
      },
      { '<leader>gL', pick_recent_commits, desc = 'git diff of the [L]ast commits, picked from a list' },
      { '<leader>gV', '<cmd>CodeDiff history %<cr>', desc = 'git [V]iew file history' },
    },
  },
}
