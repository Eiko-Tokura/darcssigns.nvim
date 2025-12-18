# DarcsSigns.nvim

Neovim plugin that shows Darcs working tree changes in the sign column (via extmarks) and provides basic hunk navigation + preview.

## Requirements

- Neovim 0.10+ (uses `vim.system` and `vim.diff`)
- `darcs` in `$PATH`

## Install

Use your plugin manager of choice; the plugin entrypoint is `require('darcssigns').setup()`.

## Setup

```lua
require('darcssigns').setup({
  enabled = true,
  minimal = false,
  debounce_ms = 200,
  signs = {
    add    = { text = '+', hl = 'DarcsSignsAdd' },
    change = { text = '~', hl = 'DarcsSignsChange' },
    delete = { text = '_', hl = 'DarcsSignsDelete' },
  },
  show_deleted_anchor = true,
  wrap_navigation = true,
  backend = {
    mode = 'auto', -- 'auto' | 'parse_diff' | 'pristine_diff'
    look_for_adds = false,
  },
})
```

`minimal = true` switches the default sign characters to a thin bar style (`┃`/`▁`) to reduce visual noise (you can still override `signs` explicitly).

Suggested mappings (defaults are **off**):

```lua
vim.keymap.set('n', ']c', require('darcssigns').next_hunk)
vim.keymap.set('n', '[c', require('darcssigns').prev_hunk)
vim.keymap.set('n', '<leader>hp', require('darcssigns').preview_hunk)
```

## Commands

- `:DarcsSigns toggle|enable|disable|refresh|next_hunk|prev_hunk|preview_hunk`
- `:Darcs log` opens output in a scratch buffer.
- `:Darcs record` opens an interactive terminal buffer.
- `:Darcs {other args...}` shows output in a floating window.
