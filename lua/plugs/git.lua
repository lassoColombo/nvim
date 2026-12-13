return {
  {
    'lewis6991/gitsigns.nvim',
    event = 'VeryLazy',
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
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
    'sindrets/diffview.nvim',
    cmd = { 'DiffviewOpen', 'DiffviewFileHistory', 'DiffviewClose' },
    opts = {
      enhanced_diff_hl = true,
      view = { merge_tool = { layout = 'diff3_mixed' } },
    },
    keys = {
      { '<leader>gv', '<cmd>DiffviewOpen<cr>', desc = 'git [v]iew diff (working tree)' },
      { '<leader>gV', '<cmd>DiffviewFileHistory %<cr>', desc = 'git [V]iew file history' },
      -- diffview reloads its file list only when the git index changes, not when files are edited
      { '<leader>gu', '<cmd>DiffviewRefresh<cr>', desc = 'git diffview [u]pdate file list' },
      { '<leader>gx', '<cmd>DiffviewClose<cr>', desc = 'git close diffview [x]' },
    },
  },
}
