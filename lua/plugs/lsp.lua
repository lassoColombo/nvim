return {
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      { 'williamboman/mason.nvim', opts = {} },
      'hrsh7th/cmp-nvim-lsp',
      'b0o/schemastore.nvim',
    },
    config = function()
      vim.lsp.config('*', { capabilities = require('cmp_nvim_lsp').default_capabilities() })

      -- lspconfig's defaults, merged with after/lsp/<name>.lua where a server needs settings
      vim.lsp.enable {
        'ansiblels',
        'bashls',
        'cssls',
        'dockerls',
        'emmet_language_server',
        'eslint',
        'golangci_lint_ls',
        'gopls',
        'helm_ls',
        'html',
        'jdtls',
        'jsonls',
        'lua_ls',
        'marksman',
        'nushell',
        'pyright',
        'ruff',
        'rust_analyzer',
        'sqls',
        'terraformls',
        'tombi',
        'ts_ls',
        'vue_ls',
        'yamlls',
      }
    end,
  },
  {
    -- Loaded at startup: it installs what is missing on VimEnter. Other spec
    -- files add the tools they use (format.lua, dap.lua); every fragment repeats
    -- opts_extend, since lazy merges fragments in import order and only sees
    -- the opts_extend of the fragments merged so far.
    'WhoIsSethDaniel/mason-tool-installer.nvim',
    dependencies = { 'williamboman/mason.nvim' },
    opts_extend = { 'ensure_installed' },
    opts = {
      ensure_installed = {
        -- language servers
        'ansible-language-server',
        'bash-language-server',
        'css-lsp',
        'dockerfile-language-server',
        'emmet-language-server',
        'eslint-lsp',
        'golangci-lint-langserver',
        'helm-ls',
        -- gopls intentionally NOT via Mason: mise builds it with its own Go, so
        -- it understands modules of the Go in use (~/.config/mise/config.toml).
        'html-lsp',
        'jdtls',
        'json-lsp',
        'lua-language-server',
        'marksman',
        'pyright',
        'ruff',
        -- rust-analyzer intentionally NOT via Mason: it must match the project
        -- toolchain. It comes from rustup's `rust-analyzer` component, via the
        -- ~/.cargo/bin proxy, which resolves per-directory from rust-toolchain.toml.
        'sqls',
        'terraform-ls',
        'tombi',
        'typescript-language-server',
        'vue-language-server',
        'yaml-language-server',
        -- linters, run by ansiblels, golangci-lint-langserver and bashls
        'ansible-lint',
        'golangci-lint',
        'shellcheck',
      },
    },
  },
  {
    'folke/lazydev.nvim',
    ft = 'lua', -- only load on lua files
    opts = {
      library = {
        -- See the configuration section for more details
        -- Load luvit types when the `vim.uv` word is found
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },
  {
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
  },
}
