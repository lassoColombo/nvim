-- nvim-dap-python: the debugpy adapter, plus a Django configuration
local M = {}

function M.setup()
  local dap = require 'dap'

  -- the adapter runs from Mason's own venv; the debuggee's python comes from
  -- resolve_python, which venv-selector replaces on every activation
  require('dap-python').setup 'debugpy-adapter'

  table.insert(dap.configurations.python, {
    type = 'python',
    request = 'launch',
    name = 'Django manage.py',
    program = '${workspaceFolder}/manage.py',
    args = function()
      return vim.split(vim.fn.input 'manage.py args: ', ' ')
    end,
    django = true,
    justMyCode = false,
  })
end

return M
