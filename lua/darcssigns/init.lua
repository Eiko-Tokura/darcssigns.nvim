---@mod darcssigns

local config = require('darcssigns.config')
local highlight = require('darcssigns.highlight')
local nav = require('darcssigns.nav')
local preview = require('darcssigns.preview')
local state = require('darcssigns.state')
local update = require('darcssigns.update')

local M = {}

---@type DarcsSignsConfig
M.config = config.resolve(nil)

---@type integer
M.ns = vim.api.nvim_create_namespace('darcssigns')

local did_setup = false

---@param cfg? DarcsSignsConfig
---@return nil
function M.setup(cfg)
  M.config = config.resolve(cfg)
  highlight.setup()
  if not did_setup then
    update.setup_autocmds(M.ns, function()
      return M.config
    end)
    did_setup = true
  end
  if M.config.enabled then
    M.enable()
  end
end

---@param bufnr? integer
---@return nil
function M.refresh(bufnr)
  if not did_setup then
    M.setup(nil)
  end
  local b = bufnr or vim.api.nvim_get_current_buf()
  update.refresh(b, M.ns, M.config)
end

---@return DarcsSignsConfig
function M.get_config()
  return M.config
end

---@param bufnr? integer
---@return nil
function M.enable(bufnr)
  if not did_setup then
    M.setup(nil)
  end
  local b = bufnr or vim.api.nvim_get_current_buf()
  local s = state.get(b)
  s.enabled = true
  update.schedule_refresh(b, M.ns, function()
    return M.config
  end)
end

---@param bufnr? integer
---@return nil
function M.disable(bufnr)
  if not did_setup then
    M.setup(nil)
  end
  local b = bufnr or vim.api.nvim_get_current_buf()
  local s = state.get(b)
  s.enabled = false
  require('darcssigns.signs').clear(b, M.ns)
  s.hunks = {}
end

---@param bufnr? integer
---@return nil
function M.toggle(bufnr)
  local b = bufnr or vim.api.nvim_get_current_buf()
  local s = state.get(b)
  if s.enabled then
    M.disable(b)
  else
    M.enable(b)
  end
end

---@return nil
function M.next_hunk()
  local b = vim.api.nvim_get_current_buf()
  local s = state.get(b)
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local line = nav.next_hunk_line(s.hunks, cur, M.config.wrap_navigation)
  if not line then
    return
  end
  vim.api.nvim_win_set_cursor(0, { line, 0 })
end

---@return nil
function M.prev_hunk()
  local b = vim.api.nvim_get_current_buf()
  local s = state.get(b)
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local line = nav.prev_hunk_line(s.hunks, cur, M.config.wrap_navigation)
  if not line then
    return
  end
  vim.api.nvim_win_set_cursor(0, { line, 0 })
end

---@return nil
function M.preview_hunk()
  local b = vim.api.nvim_get_current_buf()
  local s = state.get(b)
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local h = nav.current_hunk(s.hunks, cur)
  if not h then
    local line = nav.next_hunk_line(s.hunks, cur, false)
    if not line then
      return
    end
    h = nav.current_hunk(s.hunks, line) or s.hunks[1]
  end
  if not h then
    return
  end
  preview.open(b, h, M.config, s.ref_lines)
end

return M
