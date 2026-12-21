-- yamlls applies the Kubernetes schema only to files a glob matches, and the
-- manifests here follow no naming pattern: a buffer whose top level has both
-- `apiVersion:` and `kind:` joins the `kubernetes` list when yamlls attaches.
-- Helm templates (`{{ }}`) stay out, since they are not YAML until rendered.
local function is_kubernetes_manifest(buf)
  local api_version, kind = false, false
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, 200, false)) do
    if line:find('{{', 1, true) then
      return false
    end
    api_version = api_version or line:match '^apiVersion:' ~= nil
    kind = kind or line:match '^kind:' ~= nil
  end
  return api_version and kind
end

return {
  settings = {
    redhat = { telemetry = { enabled = false } },
    yaml = {
      keyOrdering = false,
      schemaStore = {
        -- Disable built-in schemaStore support to use schemastore.nvim
        enable = false,
        url = '',
      },
      schemas = require('schemastore').yaml.schemas(),
    },
  },
  on_attach = function(client, buf)
    if not is_kubernetes_manifest(buf) then
      return
    end
    local schemas = client.settings.yaml.schemas
    schemas.kubernetes = schemas.kubernetes or {}
    table.insert(schemas.kubernetes, vim.api.nvim_buf_get_name(buf))
    client:notify('workspace/didChangeConfiguration', { settings = client.settings })
  end,
}
