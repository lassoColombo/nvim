return {
  -- an in-process language server completing the classes and ids of the
  -- stylesheets a file links or embeds. Loaded at startup: loaded later, it
  -- skips the buffer that triggered the load.
  'Jezda1337/nvim-html-css',
  lazy = false,
  dependencies = { 'nvim-treesitter/nvim-treesitter' },
  main = 'html-css',
  opts = {
    enable_on = { 'html', 'vue', 'css', 'less', 'scss' }, -- file extensions, not filetypes
  },
}
