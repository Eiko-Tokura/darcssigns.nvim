---@mod darcssigns.hunks

local M = {}

---@param start_a integer 1-based (vim.diff indices are 1-based)
---@param count_a integer Number of lines removed from reference text.
---@param start_b integer 1-based (may be 0 for topdelete)
---@param count_b integer Number of lines added in buffer text.
---@param buf_line_count integer Current buffer line count (for clamping anchors).
---@param show_deleted_anchor boolean If true, clamp delete hunks to a valid anchor line in the buffer.
---@return DarcsSignsHunk hunk Normalized hunk in buffer coordinates (1-based).
local function make_hunk(start_a, count_a, start_b, count_b, buf_line_count, show_deleted_anchor)
  ---@type 'add'|'change'|'delete'
  local hunk_type
  if count_a == 0 then
    hunk_type = 'add'
  elseif count_b == 0 then
    hunk_type = 'delete'
  else
    hunk_type = 'change'
  end

  local anchor = start_b
  if hunk_type == 'delete' then
    if anchor == 0 then
      anchor = 1
    end
    if show_deleted_anchor then
      if buf_line_count <= 0 then
        anchor = 1
      elseif anchor > buf_line_count then
        anchor = buf_line_count
      elseif anchor < 1 then
        anchor = 1
      end
    else
      anchor = start_b
    end
  end

  local range_start = anchor
  local range_stop = anchor
  if count_b > 0 then
    range_start = start_b
    range_stop = start_b + count_b - 1
  end

  return {
    start = range_start,
    stop = range_stop,
    type = hunk_type,
    count_a = count_a,
    count_b = count_b,
    start_a = start_a,
    start_b = start_b,
  }
end

---@param indices integer[][]
---@param buf_line_count integer Current buffer line count (for clamping anchors).
---@param show_deleted_anchor boolean If true, clamp delete hunks to a valid anchor line in the buffer.
---@return DarcsSignsHunk[] hunks Hunks sorted by start line.
function M.from_diff_indices(indices, buf_line_count, show_deleted_anchor)
  ---@type DarcsSignsHunk[]
  local hunks = {}
  for _, t in ipairs(indices or {}) do
    local start_a = t[1]
    local count_a = t[2]
    local start_b = t[3]
    local count_b = t[4]
    table.insert(hunks, make_hunk(start_a, count_a, start_b, count_b, buf_line_count, show_deleted_anchor))
  end
  table.sort(hunks, function(a, b)
    if a.start == b.start then
      return a.stop < b.stop
    end
    return a.start < b.start
  end)
  return hunks
end

---@param line string
---@return integer? a_start Reference hunk start line (1-based).
---@return integer? a_count Reference hunk line count.
---@return integer? b_start Buffer hunk start line (1-based).
---@return integer? b_count Buffer hunk line count.
local function parse_hunk_header(line)
  local a_start, a_count, b_start, b_count =
    line:match('^@@%s%-(%d+),?(%d*)%s%+(%d+),?(%d*)%s@@')
  if not a_start then
    return nil
  end
  local function to_count(s)
    if s == nil or s == '' then
      return 1
    end
    return tonumber(s)
  end
  return tonumber(a_start), to_count(a_count), tonumber(b_start), to_count(b_count)
end

---@param diff_text string
---@param buf_line_count integer Current buffer line count (for clamping anchors).
---@param show_deleted_anchor boolean If true, clamp delete hunks to a valid anchor line in the buffer.
---@return DarcsSignsHunk[] hunks Parsed hunks sorted by start line (buffer side).
function M.from_unified_diff(diff_text, buf_line_count, show_deleted_anchor)
  ---@type DarcsSignsHunk[]
  local hunks = {}
  if diff_text == '' then
    return hunks
  end
  for _, line in ipairs(vim.split(diff_text, '\n', { plain = true })) do
    local a_start, a_count, b_start, b_count = parse_hunk_header(line)
    if a_start then
      table.insert(hunks, make_hunk(a_start, a_count, b_start, b_count, buf_line_count, show_deleted_anchor))
    end
  end
  table.sort(hunks, function(a, b)
    if a.start == b.start then
      return a.stop < b.stop
    end
    return a.start < b.start
  end)
  return hunks
end

return M
