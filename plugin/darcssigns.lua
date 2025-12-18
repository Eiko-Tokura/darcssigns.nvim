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

vim.api.nvim_create_user_command('Darcs', function(opts)
  local args = opts.fargs
  local root = require('darcssigns.repo').find_root_for_command(vim.api.nvim_get_current_buf())
  if not root then
    vim.notify('Darcs: not in a darcs repository', vim.log.levels.WARN)
    return
  end
  local cmd = { 'darcs' }
  vim.list_extend(cmd, args)
  local ds = require('darcssigns')
  local decision = require('darcssigns.darcs_ui').select(ds.get_config(), args)
  local ui = require('darcssigns.ui')

  if decision.mode == 'terminal' then
    ui.open_terminal_split(decision.title, cmd, root)
    return
  end

  if decision.mode == 'scratch' then
    local bufnr = ui.open_scratch_split(decision.title, decision.filetype)
    ui.set_scratch_lines(bufnr, { '$ ' .. table.concat(cmd, ' '), '', '(running...)' })
    vim.system(cmd, { cwd = root, text = true }, function(obj)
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

  vim.system(cmd, { cwd = root, text = true }, function(obj)
    vim.schedule(function()
      local out = (obj.stdout or '') .. (obj.stderr or '')
      if out == '' then
        out = ('(darcs exited with code %d)'):format(obj.code)
      end
      local lines = vim.split(out, '\n', { plain = true })
      vim.lsp.util.open_floating_preview(lines, 'text', { border = 'rounded', focusable = true })
    end)
  end)
end, {
  nargs = '*',
  complete = function(arglead, cmdline, cursorpos)
    return require('darcssigns.darcs_complete').complete(arglead, cmdline, cursorpos)
  end,
})
