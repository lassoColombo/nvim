return {
  'nvim-treesitter/nvim-treesitter-context',
  event = 'BufEnter',
  keys = {
    {
      '<leader><leader><leader>c',
      function()
        local context = require 'treesitter-context'
        context.toggle()
        require 'toggle'('treesitter context', context.enabled())
      end,
      desc = '[T]oggle [C]ontext',
    },
  },
  opts = {
    on_attach = function(buf) -- return false to disable attaching
      local ft = vim.bo[buf].filetype
      return ft == 'yaml' or ft == 'json'
    end,
  },
}
