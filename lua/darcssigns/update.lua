---@mod darcssigns.update

local backend = require('darcssigns.backend.darcs')
local hunks = require('darcssigns.hunks')
local repo = require('darcssigns.repo')
local signs = require('darcssigns.signs')
local state = require('darcssigns.state')

local M = {}

---@param bufnr integer
---@return boolean ok True if this buffer represents a real on-disk file we should attach to.
local function is_file_buffer(bufnr)
  if vim.bo[bufnr].buftype ~= '' then
    return false
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == '' then
    return false
  end
  if name:find('://', 1, true) then
    return false
  end
  local st = vim.uv.fs_stat(name)
  return st ~= nil and st.type == 'file'
end

---@param lines string[]
---@return string text Buffer contents as a single string separated by `\n` (no trailing newline).
local function lines_to_text(lines)
  return table.concat(lines, '\n')
end

---@param text string
---@return string normalized Command output normalized for `vim.diff` (strips trailing newline if present).
local function normalize_cmd_text(text)
  if text == '' then
    return ''
  end
  if text:sub(-1) == '\n' then
    return text:sub(1, -2)
  end
  return text
end

---@param text string
---@return string[] lines Lines split on `\n` (no trailing empty line implied).
local function text_to_lines(text)
  if text == '' then
    return {}
  end
  return vim.split(text, '\n', { plain = true })
end

---@alias DarcsSignsFileStatus 'recorded'|'pending'|'untracked'

---@param sets DarcsSignsFileSets
---@param relpath string
---@return DarcsSignsFileStatus status File classification based on darcs tracked file sets.
local function classify_file(sets, relpath)
  if sets.recorded[relpath] then
    return 'recorded'
  end
  if sets.tracked[relpath] then
    return 'pending'
  end
  return 'untracked'
end

---@alias DarcsSignsRenderKind 'diff'|'untracked'|'none'

---@param cfg DarcsSignsConfig
---@param status DarcsSignsFileStatus
---@return DarcsSignsRenderKind kind Which render pipeline to use for this file.
local function choose_render_kind(cfg, status)
  if status ~= 'untracked' then
    return 'diff'
  end
  local mode = (cfg.untracked and cfg.untracked.mode) or 'grey'
  if mode == 'ignore' then
    return 'none'
  end
  return 'untracked'
end

---@param bufnr integer
---@param ns integer
---@param cfg DarcsSignsConfig
---@param cb? fun()
---@return nil
function M.refresh(bufnr, ns, cfg, cb)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local s = state.get(bufnr)
  if not s.enabled then
    signs.clear(bufnr, ns)
    s.hunks = {}
    s.ref_lines = nil
    if cb then
      cb()
    end
    return
  end

  if not is_file_buffer(bufnr) then
    signs.clear(bufnr, ns)
    s.hunks = {}
    s.ref_lines = nil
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
    s.ref_lines = nil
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

  ---@param kind DarcsSignsRenderKind
  ---@param diff_hunks? DarcsSignsHunk[]
  ---@param ref_lines? string[]
  ---@return nil
  local function apply_plan(kind, diff_hunks, ref_lines)
    if not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end
    if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
      return
    end
    local s2 = state.get(bufnr)
    s2.tick = tick
    signs.clear(bufnr, ns)
    if kind == 'diff' then
      s2.hunks = diff_hunks or {}
      s2.ref_lines = ref_lines
      signs.place(bufnr, ns, s2.hunks, cfg)
    elseif kind == 'untracked' then
      s2.hunks = {}
      s2.ref_lines = nil
      signs.place_untracked(bufnr, ns, buf_line_count, cfg)
    else
      s2.hunks = {}
      s2.ref_lines = nil
    end
    if cb then
      cb()
    end
  end

  local mode = (cfg.backend and cfg.backend.mode) or 'auto'
  local look_for_adds = (cfg.backend and cfg.backend.look_for_adds) or false

  backend.get_file_sets(root, function(ok_sets, sets, err)
    vim.schedule(function()
      if not ok_sets or not sets then
        vim.notify('DarcsSigns: failed to query tracked files: ' .. tostring(err), vim.log.levels.DEBUG)
        -- fall back to old behavior if the query fails
      else
        local status = classify_file(sets, relpath)
        if status == 'untracked' then
          apply_plan(choose_render_kind(cfg, status), nil, nil)
          return
        end
      end

      if mode == 'parse_diff' then
        backend.get_unified_diff(root, relpath, look_for_adds, function(ok, diff)
          vim.schedule(function()
            if not ok then
              apply_plan('diff', {}, nil)
              return
            end
            apply_plan('diff', hunks.from_unified_diff(diff or '', buf_line_count, cfg.show_deleted_anchor), nil)
          end)
        end)
        return
      end

      backend.get_recorded_contents(root, relpath, function(ok, ref_text)
        vim.schedule(function()
          if ok and ref_text then
            local ref_text0 = normalize_cmd_text(ref_text)
            local ref_lines = text_to_lines(ref_text0)
            local indices = vim.diff(ref_text0, buf_text, {
              result_type = 'indices',
              algorithm = 'myers',
            })
            apply_plan('diff', hunks.from_diff_indices(indices, buf_line_count, cfg.show_deleted_anchor), ref_lines)
            return
          end

          if mode == 'pristine_diff' then
            apply_plan('diff', {}, nil)
            return
          end

          backend.get_unified_diff(root, relpath, look_for_adds, function(ok2, diff)
            vim.schedule(function()
              if not ok2 then
                apply_plan('diff', {}, nil)
                return
              end
              apply_plan('diff', hunks.from_unified_diff(diff or '', buf_line_count, cfg.show_deleted_anchor), nil)
            end)
          end)
        end)
      end)
    end)
  end)

end

---@param bufnr integer
---@param ns integer
---@param get_cfg fun(): DarcsSignsConfig
---@return nil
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
---@return nil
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
