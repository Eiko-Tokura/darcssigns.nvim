---@mod darcssigns.config

local M = {}

---@type DarcsSignsConfig
M.defaults = {
  enabled = true,
  minimal = false,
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
  local out = deep_merge(M.defaults, user_cfg or {})

  if out.minimal then
    local user_signs = user_cfg and user_cfg.signs or nil

    local function maybe_set(kind, text)
      if not user_signs or not user_signs[kind] or user_signs[kind].text == nil then
        out.signs[kind].text = text
      end
    end

    maybe_set('add', '┃')
    maybe_set('change', '┃')
    maybe_set('delete', '▁')
  end

  return out
end

return M
