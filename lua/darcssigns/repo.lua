---@mod darcssigns.repo

local M = {}

---@param path string
---@return string|nil
local function dirname(path)
  if path == '' then
    return nil
  end
  return vim.fs.dirname(path)
end

---@param path string
---@return string|nil root
function M.find_root_from_path(path)
  if path == '' then
    return nil
  end
  local markers = vim.fs.find('_darcs', { upward = true, path = path })
  local marker = markers and markers[1] or nil
  if not marker then
    return nil
  end
  return dirname(marker)
end

---@param bufnr integer
---@return string|nil root
function M.find_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == '' then
    return nil
  end
  return M.find_root_from_path(name)
end

---@return string|nil root
function M.find_root_from_cwd()
  local cwd = vim.uv.cwd()
  if not cwd or cwd == '' then
    return nil
  end
  return M.find_root_from_path(cwd)
end

---@param bufnr integer
---@return string|nil root
function M.find_root_for_command(bufnr)
  return M.find_root(bufnr) or M.find_root_from_cwd()
end

---@param root string
---@param abs_path string
---@return string|nil
function M.relpath(root, abs_path)
  if abs_path == '' then
    return nil
  end
  local rel = vim.fs.relpath(root, abs_path)
  if not rel or rel == '' then
    return nil
  end
  return rel
end

return M
