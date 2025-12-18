# DarcsSigns.nvim

Neovim plugin that shows Darcs working tree changes in the sign column (via extmarks) and provides basic hunk navigation + preview.

## Requirements

- Neovim 0.10+ (uses `vim.system` and `vim.diff`)
- `darcs` in `$PATH`

## Install

Use your plugin manager of choice; the plugin entrypoint is `require('darcssigns').setup()`.

## Setup

For using default settings just call:

```lua
require('darcssigns').setup()
```

Optional settings you may want to customize:

```lua
require('darcssigns').setup({
  enabled = true,
  sign_style = 'minimal', -- 'ascii' | 'minimal'
  debounce_ms = 200,
  signs = {
    add    = { text = '+', hl = 'DarcsSignsAdd' },
    change = { text = '~', hl = 'DarcsSignsChange' },
    delete = { text = '_', hl = 'DarcsSignsDelete' },
    untracked = { text = '┆', hl = 'DarcsSignsUntracked' },
  },
  show_deleted_anchor = true,
  wrap_navigation = true,
  backend = {
    mode = 'auto', -- 'auto' | 'parse_diff' | 'pristine_diff'
    look_for_adds = false,
  },
  darcs = {
    ui = {
      default = 'terminal', -- 'terminal' | 'scratch' | 'float'
      overrides = {
        log = 'scratch',
        status = 'scratch',
        whatsnew = 'scratch',
      },
    },
  },
  untracked = { mode = 'grey' }, -- 'grey' | 'ignore'
  preview = { ui = { default = 'scratch' } }, -- 'scratch' | 'float'
})
```

`sign_style = 'minimal'` uses `┃`/`_` bar-style signs.

Suggested mappings (defaults are **off**):

```lua
vim.keymap.set('n', ']c', require('darcssigns').next_hunk)
vim.keymap.set('n', '[c', require('darcssigns').prev_hunk)
vim.keymap.set('n', '<leader>hp', require('darcssigns').preview_hunk)
```

## Commands

- `:DarcsSigns toggle|enable|disable|refresh|next_hunk|prev_hunk|preview_hunk`
- `:Darcs {args...}` runs in the repo root and chooses UI via `darcs.ui` config (terminal by default).
- `:D {args...}` is an alias for `:Darcs`.

Argument expansion:
- `%` expands to the current buffer file (repo-relative).
- `#` expands to the alternate buffer file (repo-relative).

`:Darcs` uses the current buffer to detect the repo; if the current buffer has no path (e.g. `[No Name]`), it falls back to the current working directory.
