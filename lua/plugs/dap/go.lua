-- nvim-dap-go: the delve adapter and the Go test configurations
local M = {}

function M.setup()
  require('dap-go').setup {
    delve = {
      detached = vim.fn.has 'darwin' == 0,
    },
  }
end

return M
