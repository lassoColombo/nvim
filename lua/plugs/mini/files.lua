-- mini.files: the explorer toggle, the yank maps and the dotfiles filter

local copypath = function(manipulation)
  local absolute = (MiniFiles.get_fs_entry() or {}).path
  if absolute == nil then
    return vim.notify 'Cursor is not on valid entry'
  end

  local path = manipulation and vim.fn.fnamemodify(absolute, manipulation) or absolute
  vim.fn.setreg('"', path) -- Neovim unnamed register
  vim.fn.setreg('*', path) -- System clipboard
  vim.notify('Copied: ' .. path)
end

local copyimport = function()
  local absolute = (MiniFiles.get_fs_entry() or {}).path
  if absolute == nil then
    return vim.notify 'Cursor is not on valid entry'
  end
  local relative = vim.fn.fnamemodify(absolute, ':.')
  local noext = vim.fn.fnamemodify(relative, ':r')
  local ext = vim.fn.fnamemodify(absolute, ':e')

  local i = ''
  if ext == 'lua' then
    local p = noext:gsub('^lua/', ''):gsub('/', '.')
    i = "require('" .. p .. "')"
  elseif ext == 'py' then
    local p = noext:gsub('/', '.')
    i = 'import ' .. p
  elseif ext == 'go' then
    i = noext:gsub('/', '.')
  else
    vim.notify('cannot generate import statement for ' .. relative, vim.log.levels.WARN)
    return
  end

  vim.fn.setreg('*', i)
  vim.notify('Copied: ' .. i)
end

local show_dotfiles = true

-- The global filter reads the current choice: `MiniFiles.open` rebuilds its options
-- from `MiniFiles.config`, so the toggle survives closing the explorer.
local filter = function(fs_entry)
  return show_dotfiles or not vim.startswith(fs_entry.name, '.')
end

local toggle_dotfiles = function()
  show_dotfiles = not show_dotfiles
  require 'toggle'('show-dotfiles', show_dotfiles)
  MiniFiles.refresh { content = { filter = filter } }
end

local M = {}

function M.toggle_explorer()
  if not MiniFiles.close() then
    MiniFiles.open()
  end
end

function M.setup()
  require('mini.files').setup {
    content = { filter = filter },
    -- H toggles dotfiles (MiniFilesBufferCreate below)
    mappings = { go_out_plus = '' },
  }

  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniFilesBufferCreate',
    callback = function(args)
      local b = args.data.buf_id

      local mappings = {
        { key = 'ya', mod = '', desc = 'Yank absolute path' },
        { key = 'yr', mod = ':.', desc = 'Yank path relative to cwd' },
        { key = 'yh', mod = ':h', desc = 'Yank head' },
        { key = 'yt', mod = ':t', desc = 'Yank tail' },
        { key = 'ye', mod = ':e', desc = 'Yank extension' },
        { key = 'y~', mod = ':~', desc = 'Yank path with ~ for home' },
      }

      for _, m in ipairs(mappings) do
        vim.keymap.set('n', m.key, function()
          copypath(m.mod)
        end, { buffer = b, desc = m.desc })
      end

      vim.keymap.set('n', 'yi', copyimport, { buffer = b, desc = 'Yank import statement' })
      vim.keymap.set('n', 'H', toggle_dotfiles, { buffer = b, desc = 'Toggle dotfiles' })
    end,
  })
end

return M
