---@mod darcssigns.darcs_ui

local M = {}

---@alias DarcsSignsDarcsUiMode 'terminal'|'scratch'|'float'

---@class DarcsSignsDarcsUiDecision
---@field mode DarcsSignsDarcsUiMode
---@field title string
---@field filetype string

---@param sub string
---@return boolean interactive True if this subcommand likely requires interactive stdin/tty.
local function is_interactive(sub)
  return sub == 'record'
    or sub == 'amend-record'
    or sub == 'pull'
    or sub == 'push'
    or sub == 'send'
    or sub == 'apply'
    or sub == 'rebase'
    or sub == 'rollback'
end

---@param cfg DarcsSignsConfig
---@param args string[]
---@return DarcsSignsDarcsUiDecision decision UI decision derived from config + darcs subcommand.
function M.select(cfg, args)
  local sub = args[1] or ''
  local ui = (cfg.darcs and cfg.darcs.ui) or {}
  local overrides = ui.overrides or {}
  local mode = overrides[sub] or ui.default or 'terminal'

  if is_interactive(sub) then
    mode = 'terminal'
  end

  local title = 'darcs://'
  if sub ~= '' then
    title = title .. sub
  else
    title = title .. 'cmd'
  end

  return { mode = mode, title = title, filetype = 'darcs' }
end

return M
