local ls = require 'luasnip'

local M = {
  s = ls.snippet,
  t = ls.text_node,
  i = ls.insert_node,
  f = ls.function_node,
  c = ls.choice_node,
  rep = require('luasnip.extras').rep,
  fmt = require('luasnip.extras.fmt').fmt,
}

-- the markers a debug print cycles through, to tell one print from another in the output
function M.debug_marker_choice(jump_index)
  return M.c(jump_index, {
    M.t '$$$$',
    M.t '####',
    M.t '@@@@',
    M.t '!!!!',
    M.t '%%%%',
    M.t '^^^^',
    M.t '&&&&',
    M.t '****',
  })
end

return M
