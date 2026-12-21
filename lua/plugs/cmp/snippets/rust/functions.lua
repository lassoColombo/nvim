local u = require 'plugs.cmp.snippet_utils'

return {
  u.s(
    'func',
    u.fmt(
      [[
      {}fn {}({}) -> {} {{
        {}
      }}
  ]],
      {
        u.c(1, { u.t '', u.t 'pub ', u.t 'async ', u.t 'pub async ' }),
        u.i(2, 'name'),
        u.i(3, ''),
        u.i(4, '()'),
        u.i(5, ''),
      }
    )
  ),
  u.s(
    'func-closure',
    u.fmt(
      [[
      {}|{}| {{
        {}
      }}
  ]],
      {
        u.c(1, { u.t '', u.t 'move ' }),
        u.i(2, ''),
        u.i(3, ''),
      }
    )
  ),
  u.s(
    'func-closure-inline',
    u.fmt('|{}| {}', {
      u.i(1, 'param'),
      u.i(2, 'expression'),
    })
  ),
}
