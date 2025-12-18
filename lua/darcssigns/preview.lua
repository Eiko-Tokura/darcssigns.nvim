---@mod darcssigns.preview

local M = {}

---@param bufnr integer
---@param hunk DarcsSignsHunk
---@return string[]
local function preview_lines(bufnr, hunk)
  local header = string.format(
    '@@ -%d,%d +%d,%d @@ (%s)',
    hunk.start_a,
    hunk.count_a,
    hunk.start_b,
    hunk.count_b,
    hunk.type
  )

  if hunk.type == 'delete' and hunk.count_b == 0 then
    return { header, '', '(deletion; anchored to buffer line ' .. tostring(hunk.start) .. ')' }
  end

  local start0 = math.max(0, hunk.start - 1)
  local stop0 = math.max(0, hunk.stop)
  local lines = vim.api.nvim_buf_get_lines(bufnr, start0, stop0, false)

  local out = { header, '' }
  vim.list_extend(out, lines)
  return out
end

---@param bufnr integer
---@param hunk DarcsSignsHunk
function M.open(bufnr, hunk)
  local lines = preview_lines(bufnr, hunk)
  vim.lsp.util.open_floating_preview(lines, 'diff', {
    border = 'rounded',
    focusable = false,
  })
end

return M

