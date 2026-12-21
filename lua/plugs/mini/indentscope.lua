-- mini.indentscope: the scope guide and its [s ]s jumps
local M = {}

function M.setup()
  require('mini.indentscope').setup {
    symbol = '╎',
    options = { try_as_border = true },
    mappings = {
      -- object_scope = 'ii',
      -- object_scope_with_border = 'ai',
      goto_top = '[s',
      goto_bottom = ']s',
    },
  }
end

return M
