---@mod darcssigns.backend.darcs

local M = {}

---@class DarcsSignsCmdResult
---@field ok boolean
---@field code integer
---@field stdout string
---@field stderr string

---@param relpath string
---@return string
local function normalize_relpath(relpath)
  if relpath:sub(1, 2) == './' then
    return relpath:sub(3)
  end
  return relpath
end

---@param cmd string[]
---@param cwd string
---@param cb fun(res: DarcsSignsCmdResult)
local function run_cmd(cmd, cwd, cb)
  vim.system(cmd, { cwd = cwd, text = true }, function(obj)
    cb({
      ok = obj.code == 0,
      code = obj.code,
      stdout = obj.stdout or '',
      stderr = obj.stderr or '',
    })
  end)
end

---@class DarcsSignsFileSets
---@field recorded table<string,true>
---@field tracked table<string,true> -- recorded + pending

---@type table<string,{ at: integer, sets: DarcsSignsFileSets }>
local filesets_cache = {}

local CACHE_MS = 2000

---@param text string
---@return table<string,true>
local function parse_null_paths(text)
  ---@type table<string,true>
  local set = {}
  if text == '' then
    return set
  end
  for p in text:gmatch('([^%z]+)%z') do
    local n = normalize_relpath(p)
    if n ~= '' then
      set[n] = true
    end
  end
  return set
end

---@param root string
---@param cb fun(ok: boolean, sets?: DarcsSignsFileSets, err?: string)
function M.get_file_sets(root, cb)
  local now = vim.uv.now()
  local cached = filesets_cache[root]
  if cached and (now - cached.at) < CACHE_MS then
    cb(true, cached.sets, nil)
    return
  end

  run_cmd({ 'darcs', 'show', 'files', '--no-directories', '--no-pending', '--null', '--quiet' }, root, function(r1)
    if not r1.ok then
      cb(false, nil, r1.stderr ~= '' and r1.stderr or r1.stdout)
      return
    end
    local recorded = parse_null_paths(r1.stdout)
    run_cmd({ 'darcs', 'show', 'files', '--no-directories', '--null', '--quiet' }, root, function(r2)
      if not r2.ok then
        cb(false, nil, r2.stderr ~= '' and r2.stderr or r2.stdout)
        return
      end
      local tracked = parse_null_paths(r2.stdout)
      local sets = { recorded = recorded, tracked = tracked }
      filesets_cache[root] = { at = now, sets = sets }
      cb(true, sets, nil)
    end)
  end)
end

---@param root string
---@param relpath string
---@param cb fun(ok: boolean, text?: string, err?: string)
function M.get_recorded_contents(root, relpath, cb)
  run_cmd({ 'darcs', 'show', 'contents', '--quiet', relpath }, root, function(res)
    if res.ok then
      cb(true, res.stdout, nil)
      return
    end
    cb(false, nil, res.stderr ~= '' and res.stderr or res.stdout)
  end)
end

---@param root string
---@param relpath string
---@param look_for_adds boolean
---@param cb fun(ok: boolean, diff?: string, err?: string)
function M.get_unified_diff(root, relpath, look_for_adds, cb)
  local cmd = { 'darcs', 'diff', '--unified', '--quiet' }
  if look_for_adds then
    table.insert(cmd, '--look-for-adds')
  end
  table.insert(cmd, relpath)
  run_cmd(cmd, root, function(res)
    if res.ok then
      cb(true, res.stdout, nil)
      return
    end
    cb(false, nil, res.stderr ~= '' and res.stderr or res.stdout)
  end)
end

return M
