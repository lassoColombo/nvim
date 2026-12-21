-- Helm charts: Neovim reads their Go templates as yaml, where every `{{ }}` is
-- a syntax error. A file is part of a chart when a Chart.yaml sits above it.
local function in_chart(path)
  return vim.fs.root(path, 'Chart.yaml') ~= nil
end

local function template(path)
  if in_chart(path) then
    return 'helm'
  end
end

-- values files sit beside Chart.yaml
local function values(path)
  if vim.uv.fs_stat(vim.fs.joinpath(vim.fs.dirname(path), 'Chart.yaml')) then
    return 'yaml.helm-values'
  end
end

-- above the ansible patterns, which also match yaml under any `tasks/` or *ansible* dir
vim.filetype.add {
  pattern = {
    ['.*/templates/.*%.ya?ml'] = { template, { priority = 10 } },
    ['.*/templates/.*%.tpl'] = { template, { priority = 10 } },
    ['.*/templates/NOTES%.txt'] = { template, { priority = 10 } },
    ['.*/values[^/]*%.ya?ml'] = { values, { priority = 10 } },
  },
}
