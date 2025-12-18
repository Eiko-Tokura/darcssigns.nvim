---@mod darcssigns.config

local M = {}

---@type DarcsSignsConfig
M.defaults = {
  enabled = true,
  debounce_ms = 200,
  signs = {
    add = { text = '+', hl = 'DarcsSignsAdd' },
    change = { text = '~', hl = 'DarcsSignsChange' },
    delete = { text = '_', hl = 'DarcsSignsDelete' },
  },
  show_deleted_anchor = true,
  wrap_navigation = true,
  backend = {
    mode = 'auto',
    look_for_adds = false,
  },
}

---@param a table
---@param b table
---@return table
local function deep_merge(a, b)
  local out = vim.deepcopy(a)
  for k, v in pairs(b or {}) do
    if type(v) == 'table' and type(out[k]) == 'table' then
      out[k] = deep_merge(out[k], v)
    else
      out[k] = v
    end
  end
  return out
end

---@param user_cfg? DarcsSignsConfig
---@return DarcsSignsConfig
function M.resolve(user_cfg)
  return deep_merge(M.defaults, user_cfg or {})
end

return M

