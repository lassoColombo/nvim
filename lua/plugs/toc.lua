return {
  'richardbizik/nvim-toc',
  ft = 'markdown',
  opts = {},
  keys = {
    {
      '<leader><leader>T',
      '<cmd>TOCList<cr>',
      mode = 'n',
      ft = { 'markdown' },
      desc = 'Generate [T]OC',
    },
  },
}
