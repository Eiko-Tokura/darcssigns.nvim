---@mod darcssigns.plugin

---@param arglead string
---@return string[]
local function complete_subcommand(arglead)
  local subs = {
    'toggle',
    'enable',
    'disable',
    'refresh',
    'next_hunk',
    'prev_hunk',
    'preview_hunk',
  }
  local out = {}
  for _, s in ipairs(subs) do
    if s:find('^' .. vim.pesc(arglead)) then
      table.insert(out, s)
    end
  end
  return out
end

vim.api.nvim_create_user_command('DarcsSigns', function(opts)
  local ds = require('darcssigns')
  local sub = opts.fargs[1] or 'toggle'
  if sub == 'toggle' then
    ds.toggle()
  elseif sub == 'enable' then
    ds.enable()
  elseif sub == 'disable' then
    ds.disable()
  elseif sub == 'refresh' then
    ds.refresh()
  elseif sub == 'next_hunk' then
    ds.next_hunk()
  elseif sub == 'prev_hunk' then
    ds.prev_hunk()
  elseif sub == 'preview_hunk' then
    ds.preview_hunk()
  else
    vim.notify('DarcsSigns: unknown subcommand: ' .. sub, vim.log.levels.ERROR)
  end
end, {
  nargs = '*',
  complete = function(arglead)
    return complete_subcommand(arglead)
  end,
})

---@param root string
---@param arg string
---@return string? out
---@return string? err
local function expand_repo_arg(root, arg)
  local repo = require('darcssigns.repo')
  if arg == '%' then
    local abs = vim.api.nvim_buf_get_name(0)
    if abs == '' then
      return nil, 'no current file for %'
    end
    return repo.relpath(root, abs) or abs, nil
  end
  if arg == '#' then
    local alt = vim.fn.bufname('#')
    if alt == '' then
      return nil, 'no alternate file for #'
    end
    return repo.relpath(root, alt) or alt, nil
  end
  local expanded = vim.fn.expand(arg)
  if expanded == '' and (arg:find('%%', 1, true) or arg:find('#', 1, true)) then
    return nil, 'failed to expand ' .. arg
  end
  if expanded ~= arg then
    local rel = repo.relpath(root, expanded)
    if rel then
      return rel, nil
    end
  end
  return expanded, nil
end

---@param arg string
---@return string? out
---@return string? err
local function expand_nonrepo_arg(arg)
  if arg == '%' then
    local abs = vim.api.nvim_buf_get_name(0)
    if abs == '' then
      return nil, 'no current file for %'
    end
    return abs, nil
  end
  if arg == '#' then
    local alt = vim.fn.bufname('#')
    if alt == '' then
      return nil, 'no alternate file for #'
    end
    return alt, nil
  end
  local expanded = vim.fn.expand(arg)
  if expanded == '' and (arg:find('%%', 1, true) or arg:find('#', 1, true)) then
    return nil, 'failed to expand ' .. arg
  end
  return expanded, nil
end

---@param opts vim.api.keyset.user_command
local function darcs_cmd(opts)
  local args = opts.fargs
  local bufnr = vim.api.nvim_get_current_buf()
  local ctx = require('darcssigns.darcs_context').select(args, bufnr)
  if ctx.needs_repo and not ctx.root then
    vim.notify('Darcs: not in a darcs repository', vim.log.levels.WARN)
    return
  end
  local expanded_args = {}
  for _, a in ipairs(args) do
    local out, err
    if ctx.root then
      out, err = expand_repo_arg(ctx.root, a)
    else
      out, err = expand_nonrepo_arg(a)
    end
    if not out then
      vim.notify('Darcs: ' .. err, vim.log.levels.ERROR)
      return
    end
    expanded_args[#expanded_args + 1] = out
  end
  local cmd = { 'darcs' }
  vim.list_extend(cmd, expanded_args)
  local ds = require('darcssigns')
  local decision = require('darcssigns.darcs_ui').select(ds.get_config(), expanded_args)
  local ui = require('darcssigns.ui')

  if decision.mode == 'terminal' then
    ui.open_terminal_split(decision.title, cmd, ctx.cwd)
    return
  end

  if decision.mode == 'scratch' then
    local bufnr = ui.open_scratch_split(decision.title, decision.filetype)
    ui.set_scratch_lines(bufnr, { '$ ' .. table.concat(cmd, ' '), '', '(running...)' })
    vim.system(cmd, { cwd = ctx.cwd, text = true }, function(obj)
      vim.schedule(function()
        local out = (obj.stdout or '') .. (obj.stderr or '')
        if out == '' then
          out = ('(darcs exited with code %d)'):format(obj.code)
        end
        ui.set_scratch_lines(bufnr, vim.split(out, '\n', { plain = true }))
      end)
    end)
    return
  end

  vim.system(cmd, { cwd = ctx.cwd, text = true }, function(obj)
    vim.schedule(function()
      local out = (obj.stdout or '') .. (obj.stderr or '')
      if out == '' then
        out = ('(darcs exited with code %d)'):format(obj.code)
      end
      local lines = vim.split(out, '\n', { plain = true })
      vim.lsp.util.open_floating_preview(lines, 'text', { border = 'rounded', focusable = true })
    end)
  end)
end

vim.api.nvim_create_user_command('Darcs', darcs_cmd, {
  nargs = '*',
  complete = function(arglead, cmdline, cursorpos)
    return require('darcssigns.darcs_complete').complete(arglead, cmdline, cursorpos)
  end,
})

-- Convenience alias: `:D ...` (avoids ambiguous abbreviation errors with `:DarcsSigns`).
vim.api.nvim_create_user_command('D', darcs_cmd, {
  nargs = '*',
  complete = function(arglead, cmdline, cursorpos)
    return require('darcssigns.darcs_complete').complete(arglead, cmdline, cursorpos)
  end,
})
