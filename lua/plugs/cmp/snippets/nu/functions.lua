local u = require 'plugs.cmp.snippet_utils'

return {
  u.s(
    'func',
    u.fmt(
      [[
      {} {} [ {} ] {{
        {}
      }}
  ]],
      {
        u.c(1, { u.t 'def', u.t 'export def', u.t 'def --env', u.t 'export def --env' }),
        u.i(2, 'name'),
        u.i(3, 'params'),
        u.i(4, 'body'),
      }
    )
  ),

  u.s(
    'func-typed',
    u.fmt(
      [[
      def {} [ {} ]: {} -> {} {{
        {}
      }}
      ]],
      {
        u.i(1, 'name'),
        u.i(2, 'params'),
        u.i(3, 'input-type'),
        u.i(4, 'output-type'),
        u.i(5, 'body'),
      }
    )
  ),
}
