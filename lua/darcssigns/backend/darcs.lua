---@mod darcssigns.backend.darcs

local M = {}

---@class DarcsSignsCmdResult
---@field ok boolean
---@field code integer
---@field stdout string
---@field stderr string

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

