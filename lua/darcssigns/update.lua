---@mod darcssigns.update

local backend = require('darcssigns.backend.darcs')
local hunks = require('darcssigns.hunks')
local repo = require('darcssigns.repo')
local signs = require('darcssigns.signs')
local state = require('darcssigns.state')

local M = {}

---@param lines string[]
---@return string
local function lines_to_text(lines)
  return table.concat(lines, '\n')
end

---@param text string
---@return string
local function normalize_cmd_text(text)
  if text == '' then
    return ''
  end
  if text:sub(-1) == '\n' then
    return text:sub(1, -2)
  end
  return text
end

---@param bufnr integer
---@param ns integer
---@param cfg DarcsSignsConfig
---@param cb? fun()
function M.refresh(bufnr, ns, cfg, cb)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local s = state.get(bufnr)
  if not s.enabled then
    signs.clear(bufnr, ns)
    s.hunks = {}
    if cb then
      cb()
    end
    return
  end

  local root = repo.find_root(bufnr)
  if not root then
    signs.clear(bufnr, ns)
    s.root = nil
    s.relpath = nil
    s.hunks = {}
    if cb then
      cb()
    end
    return
  end

  local abs = vim.api.nvim_buf_get_name(bufnr)
  local relpath = repo.relpath(root, abs)
  if not relpath then
    signs.clear(bufnr, ns)
    if cb then
      cb()
    end
    return
  end

  s.root = root
  s.relpath = relpath

  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local buf_lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local buf_text = lines_to_text(buf_lines)
  local buf_line_count = #buf_lines

  ---@param new_hunks DarcsSignsHunk[]
  local function apply_hunks(new_hunks)
    if not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end
    if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
      return
    end
    local s2 = state.get(bufnr)
    s2.tick = tick
    s2.hunks = new_hunks
    signs.clear(bufnr, ns)
    signs.place(bufnr, ns, new_hunks, cfg)
    if cb then
      cb()
    end
  end

  local mode = (cfg.backend and cfg.backend.mode) or 'auto'
  local look_for_adds = (cfg.backend and cfg.backend.look_for_adds) or false

  if mode == 'parse_diff' then
    backend.get_unified_diff(root, relpath, look_for_adds, function(ok, diff)
      vim.schedule(function()
        if not ok then
          apply_hunks({})
          return
        end
        apply_hunks(hunks.from_unified_diff(diff or '', buf_line_count, cfg.show_deleted_anchor))
      end)
    end)
    return
  end

  local function pristine_then_maybe_fallback()
    backend.get_recorded_contents(root, relpath, function(ok, ref_text)
      vim.schedule(function()
        if ok and ref_text then
          local ref_text0 = normalize_cmd_text(ref_text)
          local indices = vim.diff(ref_text0, buf_text, {
            result_type = 'indices',
            algorithm = 'myers',
          })
          apply_hunks(hunks.from_diff_indices(indices, buf_line_count, cfg.show_deleted_anchor))
          return
        end

        if mode == 'pristine_diff' then
          apply_hunks({})
          return
        end

        backend.get_unified_diff(root, relpath, look_for_adds, function(ok2, diff)
          vim.schedule(function()
            if not ok2 then
              apply_hunks({})
              return
            end
            apply_hunks(hunks.from_unified_diff(diff or '', buf_line_count, cfg.show_deleted_anchor))
          end)
        end)
      end)
    end)
  end

  pristine_then_maybe_fallback()
end

---@param bufnr integer
---@param ns integer
---@param get_cfg fun(): DarcsSignsConfig
function M.schedule_refresh(bufnr, ns, get_cfg)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local s = state.get(bufnr)
  if not s.timer then
    s.timer = vim.uv.new_timer()
  end
  s.timer:stop()
  s.timer:start(get_cfg().debounce_ms, 0, function()
    s.timer:stop()
    vim.schedule(function()
      M.refresh(bufnr, ns, get_cfg())
    end)
  end)
end

---@param ns integer
---@param get_cfg fun(): DarcsSignsConfig
function M.setup_autocmds(ns, get_cfg)
  local group = vim.api.nvim_create_augroup('DarcsSigns', { clear = true })

  local function on_event(args)
    local bufnr = args.buf
    local s = state.get(bufnr)
    if not s.enabled then
      return
    end
    M.schedule_refresh(bufnr, ns, get_cfg)
  end

  vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'TextChanged', 'TextChangedI' }, {
    group = group,
    callback = on_event,
  })

  vim.api.nvim_create_autocmd('BufWipeout', {
    group = group,
    callback = function(args)
      state.clear(args.buf)
    end,
  })
end

return M
