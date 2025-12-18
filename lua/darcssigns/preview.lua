---@mod darcssigns.preview

local M = {}

---@param hunk DarcsSignsHunk
---@return string header Unified diff-style header for the hunk.
local function header_line(hunk)
  return string.format('@@ -%d,%d +%d,%d @@', hunk.start_a, hunk.count_a, hunk.start_b, hunk.count_b)
end

---@param hunk DarcsSignsHunk
---@param ref_lines string[]
---@param buf_lines string[]
---@return string[] lines Rendered hunk as `-` (recorded) and `+` (buffer) lines, without context.
local function render_changed_lines(hunk, ref_lines, buf_lines)
  local out = { header_line(hunk) }

  local function slice(lines, start_1, count)
    local res = {}
    if count <= 0 then
      return res
    end
    for i = start_1, start_1 + count - 1 do
      res[#res + 1] = lines[i] or ''
    end
    return res
  end

  local removed = slice(ref_lines, math.max(1, hunk.start_a), hunk.count_a)
  local added = slice(buf_lines, math.max(1, hunk.start_b), hunk.count_b)

  for _, l in ipairs(removed) do
    out[#out + 1] = '-' .. l
  end
  for _, l in ipairs(added) do
    out[#out + 1] = '+' .. l
  end

  return out
end

---@param bufnr integer
---@param hunk DarcsSignsHunk
---@param cfg DarcsSignsConfig
---@param ref_lines? string[]
---@return nil
function M.open(bufnr, hunk, cfg, ref_lines)
  local buf_lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local lines = render_changed_lines(hunk, ref_lines or {}, buf_lines)

  local ui_default = (((cfg.preview or {}).ui or {}).default) or 'scratch'
  if ui_default == 'float' then
    vim.lsp.util.open_floating_preview(lines, 'diff', {
      border = 'rounded',
      focusable = false,
    })
    return
  end

  local ui = require('darcssigns.ui')
  local pbufnr = ui.open_scratch_split('darcssigns://hunk', 'diff')
  ui.set_scratch_lines(pbufnr, lines)
end

return M
