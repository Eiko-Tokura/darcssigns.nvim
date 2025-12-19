---@mod darcssigns.repo

local M = {}

---@param path string
---@return string|nil root Darcs repo root directory (directory containing `_darcs/`), if found.
function M.find_root_from_path(path)
  if path == '' then
    return nil
  end
  local start = path
  local st = vim.uv.fs_stat(start)
  if st and st.type == 'file' then
    start = vim.fs.dirname(start)
  end

  local dir = start
  while dir and dir ~= '' do
    local candidate = dir .. '/_darcs'
    local cst = vim.uv.fs_stat(candidate)
    if cst and cst.type == 'directory' then
      return dir
    end
    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      break
    end
    dir = parent
  end

  return nil
end

---@param bufnr integer
---@return string|nil root Repo root for the file backing `bufnr`, or nil if buffer has no path / not in a repo.
function M.find_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == '' then
    return nil
  end
  return M.find_root_from_path(name)
end

---@return string|nil root Repo root for current working directory, or nil.
function M.find_root_from_cwd()
  local cwd = vim.uv.cwd()
  if not cwd or cwd == '' then
    return nil
  end
  return M.find_root_from_path(cwd)
end

---@param bufnr integer
---@return string|nil root Repo root for commands (buffer path preferred, CWD fallback).
function M.find_root_for_command(bufnr)
  return M.find_root(bufnr) or M.find_root_from_cwd()
end

---@param root string
---@param abs_path string
---@return string|nil relpath Path relative to `root`, or nil if not related.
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
