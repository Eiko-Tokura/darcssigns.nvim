---@mod darcssigns.darcs_complete

local repo = require('darcssigns.repo')

local M = {}

---@type string[]
local DARCS_COMMANDS = {
  'help',
  'initialize',
  'add',
  'whatsnew',
  'status',
  'record',
  'clone',
  'pull',
  'push',
  'move',
  'remove',
  'replace',
  'log',
  'annotate',
  'diff',
  'show',
  'test',
  'revert',
  'unrevert',
  'amend',
  'rebase',
  'rollback',
  'unrecord',
  'obliterate',
  'clean',
  'tag',
  'setpref',
  'send',
  'apply',
  'optimize',
  'dist',
  'mark-conflicts',
  'repair',
  'convert',
  'fetch',
}

---@type string[]
local DARCS_SHOW_SUBCOMMANDS = {
  'contents',
  'dependencies',
  'files',
  'index',
  'pristine',
  'repo',
  'authors',
  'tags',
  'patch-index',
}

---@param s string
---@return string escaped Glob-escaped string (treats input as literal prefix).
local function escape_glob(s)
  return (s:gsub('([%[%]%*%?\\])', '\\%1'))
end

---@param items string[]
---@param prefix string
---@return string[] matches
local function filter_prefix(items, prefix)
  if prefix == '' then
    return vim.deepcopy(items)
  end
  local out = {}
  for _, it in ipairs(items) do
    if it:find('^' .. vim.pesc(prefix)) then
      out[#out + 1] = it
    end
  end
  return out
end

---@param cmdline string
---@return string[] args Command arguments after `:Darcs` (naive whitespace splitting).
---@return boolean ends_with_space True if `cmdline` ends with whitespace.
local function parse_cmdline_args(cmdline)
  local ends_with_space = cmdline:find('%s$') ~= nil
  local words = {}
  for w in cmdline:gmatch('%S+') do
    words[#words + 1] = w
  end
  -- words[1] is usually `Darcs` (or `:Darcs` depending on caller).
  if #words == 0 then
    return {}, ends_with_space
  end
  local first = words[1]
  if first:sub(1, 1) == ':' then
    first = first:sub(2)
  end
  if first == 'Darcs' or first == 'D' then
    table.remove(words, 1)
  end
  return words, ends_with_space
end

---@param root string
---@param arglead string
---@return string[] paths Repo-relative (or root-relative) filesystem path completions.
local function complete_paths(root, arglead)
  if arglead:sub(1, 1) == '-' then
    return {}
  end
  local pattern = escape_glob(arglead) .. '*'
  local matches = vim.fn.globpath(root, pattern, false, true)
  local out = {}
  for _, p in ipairs(matches) do
    local rel = repo.relpath(root, p) or p
    local st = vim.uv.fs_stat(p)
    if st and st.type == 'directory' then
      rel = rel .. '/'
    end
    out[#out + 1] = rel
  end
  table.sort(out)
  return out
end

---@param arglead string
---@param cmdline string
---@param _cursorpos integer
---@return string[] completions
function M.complete(arglead, cmdline, _cursorpos)
  local args, ends_with_space = parse_cmdline_args(cmdline)

  local arg_index = #args
  if ends_with_space then
    arg_index = arg_index + 1
  end

  -- Completing first argument: `darcs <cmd>`
  if arg_index <= 1 then
    return filter_prefix(DARCS_COMMANDS, arglead)
  end

  local sub = args[1] or ''
  if sub == 'show' and arg_index == 2 then
    return filter_prefix(DARCS_SHOW_SUBCOMMANDS, arglead)
  end

  local root = repo.find_root_for_command(vim.api.nvim_get_current_buf())
  if not root then
    return {}
  end
  return complete_paths(root, arglead)
end

return M
