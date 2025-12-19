---@mod darcssigns.darcs_context

local repo = require('darcssigns.repo')

local M = {}

---@class DarcsSignsDarcsContext
---@field cwd string Working directory to run the darcs command in.
---@field root? string Darcs repo root, if available.
---@field needs_repo boolean Whether this darcs subcommand requires being inside a repo.

---@param sub string
---@return boolean
local function needs_repo(sub)
  -- Commands which do not require an existing repository.
  return not (sub == 'initialize' or sub == 'help' or sub == 'clone')
end

---@param args string[] Darcs args (without leading "darcs").
---@param bufnr integer Buffer used for context (repo lookup prefers buffer file path).
---@return DarcsSignsDarcsContext ctx
function M.select(args, bufnr)
  local sub = args[1] or ''
  local cwd = vim.uv.cwd() or ''

  local root = repo.find_root_for_command(bufnr)
  local req = needs_repo(sub)

  if req then
    return { cwd = root or cwd, root = root, needs_repo = true }
  end

  -- For non-repo commands (initialize/help/clone), always run in current working directory.
  -- In particular, `darcs initialize` must run in the target directory, not a detected repo root.
  return { cwd = cwd, root = root, needs_repo = false }
end

return M
