-- Opens a CodeDiff view in place of the one in the current tab, so the diff
-- keys swap views. :CodeDiff without arguments inside a CodeDiff tab closes it
-- instead of opening the uncommitted changes.
local function replace_codediff_view(args)
  if require('codediff').get_session() then
    vim.cmd 'CodeDiff'
  end
  vim.cmd('CodeDiff ' .. args)
end

-- The base `worktree start` records for the current branch, origin's in a
-- repo with origin, as `worktree list` compares with (branch-state-of in
-- ~/.config/agents/nushell/worktree/branch-state.nu); or nil with an error
-- shown.
local function worktree_base()
  local branch = vim.trim(vim.fn.system { 'git', 'branch', '--show-current' })
  local base = vim.trim(vim.fn.system { 'git', 'config', 'branch.' .. branch .. '.worktree-base' })
  if vim.v.shell_error ~= 0 or base == '' then
    vim.notify(branch .. ' has no recorded worktree base: use :CodeDiff <ref>...', vim.log.levels.ERROR)
    return nil
  end
  vim.fn.system { 'git', 'remote', 'get-url', 'origin' }
  if vim.v.shell_error == 0 then
    return 'origin/' .. base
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
}
