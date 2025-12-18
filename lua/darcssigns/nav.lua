---@mod darcssigns.nav

local M = {}

---@param hunks DarcsSignsHunk[] Hunks sorted by start line.
---@param cur integer Current cursor line (1-based).
---@return DarcsSignsHunk|nil hunk Hunk containing `cur` (inclusive), if any.
function M.current_hunk(hunks, cur)
  for _, h in ipairs(hunks) do
    if h.start <= cur and cur <= h.stop then
      return h
    end
  end
  return nil
end

---@param hunks DarcsSignsHunk[] Hunks sorted by start line.
---@param cur integer Current cursor line (1-based).
---@param wrap boolean Whether to wrap to the first hunk when none is after `cur`.
---@return integer|nil line Target line to jump to (1-based), or nil if none.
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

---@param hunks DarcsSignsHunk[] Hunks sorted by start line.
---@param cur integer Current cursor line (1-based).
---@param wrap boolean Whether to wrap to the last hunk when none is before `cur`.
---@return integer|nil line Target line to jump to (1-based), or nil if none.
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
