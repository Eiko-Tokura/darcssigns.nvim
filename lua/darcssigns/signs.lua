---@mod darcssigns.signs

local M = {}

---@param bufnr integer
---@param ns integer Extmark namespace id.
function M.clear(bufnr, ns)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
end

---@param bufnr integer
---@param ns integer Extmark namespace id.
---@param hunks DarcsSignsHunk[] Hunks to render (in buffer coordinates).
---@param cfg DarcsSignsConfig Resolved plugin configuration.
function M.place(bufnr, ns, hunks, cfg)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local sign_cfg = cfg.signs
  for _, h in ipairs(hunks) do
    local sign = sign_cfg[h.type]
    if sign then
      local start0 = math.max(0, h.start - 1)
      local stop0 = math.max(0, h.stop - 1)
      for line0 = start0, stop0 do
        vim.api.nvim_buf_set_extmark(bufnr, ns, line0, 0, {
          sign_text = sign.text,
          sign_hl_group = sign.hl,
          priority = 10,
        })
      end
    end
  end
end

---@param bufnr integer
---@param ns integer Extmark namespace id.
---@param line_count integer Number of lines in the buffer.
---@param cfg DarcsSignsConfig Resolved plugin configuration.
---@return nil
function M.place_untracked(bufnr, ns, line_count, cfg)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local sign = cfg.signs.untracked
  if not sign or line_count <= 0 then
    return
  end
  for line0 = 0, line_count - 1 do
    vim.api.nvim_buf_set_extmark(bufnr, ns, line0, 0, {
      sign_text = sign.text,
      sign_hl_group = sign.hl,
      priority = 10,
    })
  end
end

return M
