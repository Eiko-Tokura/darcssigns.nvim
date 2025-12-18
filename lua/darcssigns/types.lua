---@meta

---@class DarcsSignsHunk
---@field start integer   -- inclusive, 1-based buffer line (anchor line for deletions)
---@field stop integer    -- inclusive, 1-based buffer line (same as start for deletions)
---@field type 'add'|'change'|'delete'|'untracked'
---@field count_a integer -- lines removed from reference
---@field count_b integer -- lines added in buffer
---@field start_a integer -- reference start line (1-based)
---@field start_b integer -- buffer start line (1-based; may be 0 for topdelete in `vim.diff` semantics)

---@class DarcsSignsBackendModeConfig
---@field mode? 'auto'|'parse_diff'|'pristine_diff'
---@field look_for_adds? boolean

---@class DarcsSignsSignConfig
---@field text string
---@field hl string

---@class DarcsSignsConfig
---@field enabled boolean
---@field minimal? boolean
---@field sign_style? 'ascii'|'gitsigns'
---@field debounce_ms integer
---@field signs { add: DarcsSignsSignConfig, change: DarcsSignsSignConfig, delete: DarcsSignsSignConfig, untracked: DarcsSignsSignConfig }
---@field show_deleted_anchor boolean
---@field wrap_navigation boolean
---@field backend DarcsSignsBackendModeConfig
---@field darcs? { ui?: DarcsSignsDarcsUiConfig }

---@class DarcsSignsUntrackedConfig
---@field mode? 'grey'|'ignore'

---@class DarcsSignsPreviewUiConfig
---@field default? 'scratch'|'float'

---@class DarcsSignsPreviewConfig
---@field ui? DarcsSignsPreviewUiConfig


---@class DarcsSignsDarcsUiConfig
---@field default? 'terminal'|'scratch'|'float'
---@field overrides? table<string,'terminal'|'scratch'|'float'>
