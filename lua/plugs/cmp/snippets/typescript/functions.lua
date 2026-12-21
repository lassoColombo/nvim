local u = require 'plugs.cmp.snippet_utils'

-- an async function returns a Promise of the declared type
local function promise_open(args)
  return args[1][1] == 'async ' and 'Promise<' or ''
end

local function promise_close(args)
  return args[1][1] == 'async ' and '>' or ''
end

return {
  u.s(
    'func',
    u.fmt(
      [[
      {}function {}({}): {}{}{} {{
        {}
      }}
  ]],
      {
        u.c(1, { u.t '', u.t 'async ' }),
        u.i(2, 'name'),
        u.i(3, ''),
        u.f(promise_open, { 1 }),
        u.i(4, 'void'),
        u.f(promise_close, { 1 }),
        u.i(5, ''),
      }
    )
  ),
  u.s(
    'func-arrow',
    u.fmt(
      [[
      const {} = {}({}): {}{}{} => {{
        {}
      }}
  ]],
      {
        u.i(1, 'name'),
        u.c(2, { u.t '', u.t 'async ' }),
        u.i(3, ''),
        u.f(promise_open, { 2 }),
        u.i(4, 'void'),
        u.f(promise_close, { 2 }),
        u.i(5, ''),
      }
    )
  ),
  u.s(
    'func-anon',
    u.fmt(
      [[
      function({}): {} {{
        {}
      }}
  ]],
      {
        u.i(1, ''),
        u.i(2, 'void'),
        u.i(3, ''),
      }
    )
  ),
  u.s(
    'promise',
    u.fmt(
      [[
      new Promise<{}>((resolve, reject) => {{
        {}
      }})
  ]],
      {
        u.i(1, 'Type'),
        u.i(2, ''),
      }
    )
  ),
}
