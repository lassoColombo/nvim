return {
  'nvim-mini/mini.nvim',
  -- statusline and the default explorer (`nvim <dir>`) are needed at startup
  lazy = false,
  keys = {
    {
      '<leader>e',
      function()
        require('plugs.mini.files').toggle_explorer()
      end,
      desc = '[E]xplorer',
    },
    {
      '<leader><leader><leader>S',
      function()
        vim.b.miniindentscope_disable = not vim.b.miniindentscope_disable
        require 'toggle'('indentscope', not vim.b.miniindentscope_disable)
      end,
      desc = '[T]oggle indent[S]cope',
    },
  },
  config = function()
    require('plugs.mini.files').setup()
    require('plugs.mini.ai').setup()
    require('plugs.mini.hipatterns').setup()
    require('mini.surround').setup()
    require('mini.pairs').setup()
    require('plugs.mini.indentscope').setup()

    require('mini.icons').setup()
    -- telescope and codediff ask for nvim-web-devicons: serve them mini.icons
    MiniIcons.mock_nvim_web_devicons()
    require('mini.statusline').setup()
    -- replaces vim.notify and shows LSP progress, in a float that takes 'winborder';
    -- the default winblend blends the transparent float into a near-black band over the cursor line
    require('mini.notify').setup { window = { winblend = 0 } }
  end,
}
