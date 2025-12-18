---@mod darcssigns.ui

local M = {}

---@param title string
---@param filetype string
---@return integer bufnr New scratch buffer number.
---@return integer winid Window id of the created split.
function M.open_scratch_split(title, filetype)
  vim.cmd('botright new')
  local winid = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()

  vim.api.nvim_buf_set_name(bufnr, title)
  vim.bo[bufnr].buftype = 'nofile'
  vim.bo[bufnr].bufhidden = 'wipe'
  vim.bo[bufnr].swapfile = false
  vim.bo[bufnr].undofile = false
  vim.bo[bufnr].filetype = filetype
  vim.bo[bufnr].modifiable = false
  vim.bo[bufnr].readonly = true

  return bufnr, winid
end

---@param bufnr integer
---@param lines string[]
---@return nil
function M.set_scratch_lines(bufnr, lines)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  vim.bo[bufnr].modifiable = true
  vim.bo[bufnr].readonly = false
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  vim.bo[bufnr].modifiable = false
  vim.bo[bufnr].readonly = true
end

---@param title string
---@param cmd string[]
---@param cwd string
---@return integer bufnr Terminal buffer number.
---@return integer winid Window id of the created split.
function M.open_terminal_split(title, cmd, cwd)
  vim.cmd('botright new')
  local winid = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()

  vim.api.nvim_buf_set_name(bufnr, title)
  vim.bo[bufnr].bufhidden = 'wipe'
  vim.bo[bufnr].swapfile = false
  vim.bo[bufnr].undofile = false

  vim.fn.termopen(cmd, { cwd = cwd })
  vim.cmd('startinsert')
  return bufnr, winid
end

return M
