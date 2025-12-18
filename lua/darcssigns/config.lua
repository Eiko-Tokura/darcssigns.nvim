---@mod darcssigns.config

local M = {}

---@param style 'ascii'|'gitsigns' Sign preset name.
---@return { add: string, change: string, delete: string, untracked: string } texts Default sign glyphs per change type.
local function sign_texts_for_style(style)
  if style == 'gitsigns' then
    return { add = '┃', change = '┃', delete = '_', untracked = '┆' }
  end
  return { add = '+', change = '~', delete = '_', untracked = '?' }
end

---@type DarcsSignsConfig
M.defaults = {
  enabled = true,
  minimal = false,
  sign_style = 'ascii',
  debounce_ms = 200,
  signs = {
    add = { text = '+', hl = 'DarcsSignsAdd' },
    change = { text = '~', hl = 'DarcsSignsChange' },
    delete = { text = '_', hl = 'DarcsSignsDelete' },
    untracked = { text = '┆', hl = 'DarcsSignsUntracked' },
  },
  show_deleted_anchor = true,
  wrap_navigation = true,
  backend = {
    mode = 'auto',
    look_for_adds = false,
  },
  darcs = {
    ui = {
      default = 'terminal',
      overrides = {
        log = 'scratch',
        status = 'scratch',
        whatsnew = 'scratch',
      },
    },
  },
  untracked = {
    mode = 'grey',
  },
  preview = {
    ui = {
      default = 'float',
    },
  },
}

---@param a table Base table (treated as immutable).
---@param b table Overlay table (treated as immutable).
---@return table merged Deep-merged result (new table).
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

---@param user_cfg? DarcsSignsConfig User-provided config (not mutated).
---@return DarcsSignsConfig resolved Fully-resolved config (new table).
function M.resolve(user_cfg)
  local merged = deep_merge(M.defaults, user_cfg or {})

  local style = merged.sign_style or 'ascii'
  if merged.minimal then
    style = 'gitsigns'
  end

  local base_texts = sign_texts_for_style(style)

  ---@type DarcsSignsConfig
  local out = vim.deepcopy(merged)
  out.sign_style = style

  local user_signs = user_cfg and user_cfg.signs or nil

  out.signs.add.text = (user_signs and user_signs.add and user_signs.add.text) or base_texts.add
  out.signs.change.text = (user_signs and user_signs.change and user_signs.change.text) or base_texts.change
  out.signs.delete.text = (user_signs and user_signs.delete and user_signs.delete.text) or base_texts.delete
  out.signs.untracked.text = (user_signs and user_signs.untracked and user_signs.untracked.text) or base_texts.untracked

  return out
end

return M
