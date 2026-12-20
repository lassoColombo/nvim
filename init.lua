require 'opts'
require 'keys'
require 'aucmds'
require('filewatch').setup()
require('sessions').setup()

local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- every lua/plugs/<concern>.lua (or <concern>/init.lua) returns lazy specs;
-- no plugin needs luarocks, which would want a Lua 5.1 this machine lacks
require('lazy').setup('plugs', { rocks = { enabled = false } })
