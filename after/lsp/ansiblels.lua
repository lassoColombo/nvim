-- No Ansible is installed outside Mason: ansible-lint's venv carries the
-- ansible-core it runs on, and ansiblels takes ansible-doc (module hover and
-- completion) from there.
local venv_bin = vim.fn.stdpath 'data' .. '/mason/packages/ansible-lint/venv/bin/'

return {
  settings = {
    ansible = {
      ansible = { path = venv_bin .. 'ansible' },
      python = { interpreterPath = venv_bin .. 'python' },
    },
  },
}
