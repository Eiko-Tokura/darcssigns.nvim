---@mod darcssigns.nav

local M = {}

---@param hunks DarcsSignsHunk[]
---@param cur integer
---@return DarcsSignsHunk|nil
function M.current_hunk(hunks, cur)
  for _, h in ipairs(hunks) do
    if h.start <= cur and cur <= h.stop then
      return h
    end
  end
  return nil
end

---@param hunks DarcsSignsHunk[]
---@param cur integer
---@param wrap boolean
---@return integer|nil
function M.next_hunk_line(hunks, cur, wrap)
  local best
  for _, h in ipairs(hunks) do
    if h.start > cur and (not best or h.start < best) then
      best = h.start
    end
  end
  if best then
    return best
  end
  if wrap and hunks[1] then
    return hunks[1].start
  end
  return nil
end

---@param hunks DarcsSignsHunk[]
---@param cur integer
---@param wrap boolean
---@return integer|nil
function M.prev_hunk_line(hunks, cur, wrap)
  local best
  for _, h in ipairs(hunks) do
    if h.start < cur and (not best or h.start > best) then
      best = h.start
    end
  end
  if best then
    return best
  end
  if wrap and hunks[#hunks] then
    return hunks[#hunks].start
  end
  return nil
end

return M

