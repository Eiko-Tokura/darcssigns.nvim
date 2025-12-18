---@mod darcssigns.state

local M = {}

---@class DarcsSignsBufState
---@field enabled boolean
---@field root? string
---@field relpath? string
---@field hunks DarcsSignsHunk[]
---@field ref_lines? string[]
---@field tick integer
---@field timer? uv_timer_t

---@type table<integer, DarcsSignsBufState>
local state = {}

---@param bufnr integer
---@return DarcsSignsBufState s Per-buffer mutable runtime state (created if missing).
function M.get(bufnr)
  local s = state[bufnr]
  if s then
    return s
  end
  s = { enabled = true, hunks = {}, tick = -1 }
  state[bufnr] = s
  return s
end

---@param bufnr integer
---@return nil
function M.clear(bufnr)
  local s = state[bufnr]
  if not s then
    return
  end
  if s.timer then
    pcall(function()
      s.timer:stop()
      s.timer:close()
    end)
    s.timer = nil
  end
  state[bufnr] = nil
end

return M
