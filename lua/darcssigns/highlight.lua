---@mod darcssigns.highlight

local M = {}

---@param name string
---@return boolean has_color True if the highlight group resolves to any concrete color attribute.
local function hl_has_any_color(name)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = true })
  if not ok then
    return false
  end
  return hl.fg ~= nil
    or hl.bg ~= nil
    or hl.ctermfg ~= nil
    or hl.ctermbg ~= nil
    or hl.reverse ~= nil
    or (hl.cterm and hl.cterm.reverse ~= nil)
end

---@param name string
---@param fallbacks string[]
---@return integer? fg Foreground color (RGB int) derived from the first available fallback highlight.
local function derive_fg(name, fallbacks)
  for _, fb in ipairs(fallbacks) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = fb, link = true })
    if ok and hl then
      if hl.fg then
        return hl.fg
      end
      if hl.bg then
        return hl.bg
      end
    end
  end
  return nil
end

---@param group string
---@param fallbacks string[]
---@return nil
local function define_gutter_hl(group, fallbacks)
  if hl_has_any_color(group) then
    return
  end

  for _, fb in ipairs(fallbacks) do
    if hl_has_any_color(fb) then
      local fg = derive_fg(group, fallbacks)
      if fg then
        vim.api.nvim_set_hl(0, group, { fg = fg, default = true })
      else
        vim.api.nvim_set_hl(0, group, { link = fb, default = true })
      end
      return
    end
  end
end

---@return nil
function M.apply_defaults()
  -- Prefer existing gitsigns/gitgutter/signify gutter colors if present, but
  -- ensure we avoid background-heavy Diff* groups by extracting a foreground.
  define_gutter_hl('DarcsSignsAdd', {
    'GitSignsAdd',
    'GitGutterAdd',
    'SignifySignAdd',
    'DiffAddedGutter',
    'Added',
    'DiffAdd',
  })

  define_gutter_hl('DarcsSignsChange', {
    'GitSignsChange',
    'GitGutterChange',
    'SignifySignChange',
    'DiffModifiedGutter',
    'Changed',
    'DiffChange',
  })

  define_gutter_hl('DarcsSignsDelete', {
    'GitSignsDelete',
    'GitGutterDelete',
    'SignifySignDelete',
    'DiffRemovedGutter',
    'Removed',
    'DiffDelete',
  })

  if not hl_has_any_color('DarcsSignsUntracked') then
    vim.api.nvim_set_hl(0, 'DarcsSignsUntracked', { link = 'NonText', default = true })
  end
end

---@return nil
function M.setup()
  M.apply_defaults()
  local group = vim.api.nvim_create_augroup('DarcsSignsHighlights', { clear = true })
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = function()
      M.apply_defaults()
    end,
  })
end

return M
