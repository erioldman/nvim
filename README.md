# Neovim Configuration

My personal Neovim configuration, built from scratch using Lua and [lazy.nvim](https://github.com/folke/lazy.nvim).

The goal is a lightweight, modular, and maintainable setup with full control over installed plugins and editor behavior.

## Requirements

- [Neovim](https://neovim.io/) >= 0.11.0 (built with LuaJIT)
- [Git](https://git-scm.com/) >= 2.19.0
- [LuaRocks](https://luarocks.org/)
- A [Nerd Font](https://www.nerdfonts.com/) (optional, for icons)

## Installation

Back up your existing configuration if necessary, then clone this repository:

```bash
git clone https://github.com/erioldman/nvim.git ~/.config/nvim
```

Open Neovim:

```bash
nvim
```

lazy.nvim automatically installs the declared plugins.

## Plugin Manager

[**lazy.nvim**](https://github.com/folke/lazy.nvim) manages plugin installation, updates, dependencies, and loading.

No predefined distribution or plugin collection is used. Every plugin is explicitly declared in the configuration.

## Plugins

| Plugin | Purpose |
|---|---|
| [aerial.nvim](https://github.com/stevearc/aerial.nvim) | Outline panel for code symbols |
| [auto-save.nvim](https://github.com/okuuva/auto-save.nvim) | Autosaves modified buffers |
| [autoclose.nvim](https://github.com/m4xshen/autoclose.nvim) | Inserts matching closing brackets and quotes |
| [blink.cmp](https://github.com/Saghen/blink.cmp) | Completion engine |
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | Git signs, hunk actions, and diff view |
| [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | LSP configurations |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | External tool installer |
| [mason-lspconfig.nvim](https://github.com/mason-org/mason-lspconfig.nvim) | Mason and LSP integration |
| [neo-tree.nvim](https://github.com/nvim-neo-tree/neo-tree.nvim) | File explorer tree |
| [nvim-surround](https://github.com/kylechui/nvim-surround) | Add, change, and delete surrounding pairs |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) | Tree-sitter syntax highlighting |
| [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context) | Sticky context for enclosing scopes |
| [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) | Colorscheme |

### Language Servers and Tools

| Tool | Purpose |
|---|---|
| [Pyright](https://github.com/microsoft/pyright) | Python language server |
| [Ruff](https://github.com/astral-sh/ruff) | Python linting and code actions |
| [rust-analyzer](https://github.com/rust-lang/rust-analyzer) | Rust language server |
| [gopls](https://github.com/golang/tools/tree/master/gopls) | Go language server |

## Configuration Structure

```text
~/.config/nvim/
├── init.lua
├── lazy-lock.json
├── lua/
│   ├── config/
│   │   ├── options.lua
│   │   ├── keymaps.lua
│   │   └── lsp.lua
│   └── plugins/
│       ├── colorscheme.lua
│       ├── aerial.lua
│       ├── auto-save.lua
│       ├── autoclose.lua
│       ├── blink.lua
│       ├── gitsigns.lua
│       ├── lsp.lua
│       ├── mason.lua
│       ├── neo-tree.lua
│       ├── nvim-surround.lua
│       ├── treesitter.lua
│       └── treesitter-context.lua
└── .gitignore
```

### Configuration Files

**`init.lua`**
- Sets space as the leader key (`mapleader`).
- Bootstraps lazy.nvim.
- Loads editor options, keymaps, and LSP configuration.
- Initializes the plugin manager.

**`lua/config/options.lua`**
- Uses the system clipboard for all yanks and pastes (`unnamedplus`).
- Wraps long lines at word boundaries (`wrap`, `linebreak`).
- Lets `h` and `l` cross line boundaries (`whichwrap`).
- Shows hybrid line numbers: absolute on the cursor line, relative everywhere else (`number`, `relativenumber`).
- Indents with 4 spaces instead of tabs (`expandtab`, `shiftwidth`, `tabstop`, `softtabstop` set to 4, plus `smartindent`).

**`lua/config/keymaps.lua`**
- Maps `Esc` in Normal mode to dismiss floating windows (hover, diagnostics) and then clear search highlights.
- Maps `<leader>e` to toggle (hide/unhide) the Neo-tree window.
- Maps `<leader>d` to show the full diagnostic message for the line under the cursor.

**`lua/config/lsp.lua`**
- Configures LSP capabilities using Blink's completion capabilities.
- Enables the Ruff (Python), rust-analyzer (Rust), and gopls (Go) language servers.
- Shows diagnostics inline as virtual text (spacing 2), sorted by worst severity first.

**`lua/plugins/aerial.lua`**
- Adds [aerial.nvim](https://github.com/stevearc/aerial.nvim) as an outline panel below Neo-tree, sharing the left sidebar 50/50 in height (rebalanced on resize).
- The outline stays closed on files without symbols (e.g. `.gitignore`, README with no displayed symbols) and opens automatically when symbols are available.
- `<leader>o` focuses the outline or reopens it after closing; `q` closes the outline and keeps it closed for that file until you switch files or press `<leader>o`.
- Uses aerial's default outline keymaps: `<CR>` jump to symbol, `<C-v>`/`<C-s>` jump in split, `p` scroll without leaving, `<C-j>`/`<C-k>` move and scroll, `{`/`}` previous/next symbol, `[[`/`]]` up/down tree, `o`/`O` toggle, `l`/`L` expand, `h`/`H` collapse, `zr`/`zm` fold level, `zR`/`zM` expand/collapse all, `zx`/`zX` sync folds, `g?` help, `q` close.

**`lua/plugins/auto-save.lua`**
- Adds [auto-save.nvim](https://github.com/okuuva/auto-save.nvim) with default settings, lazy-loaded on `InsertLeave` and `TextChanged`.

**`lua/plugins/autoclose.lua`**
- Adds [autoclose.nvim](https://github.com/m4xshen/autoclose.nvim), lazy-loaded on `InsertEnter`, which inserts the matching closing bracket or quote as you type.
- `pair_spaces` is enabled, so a Space between an empty pair keeps the closing character in place (typing a Space inside `()` doesn't jump over the closing paren on the next keypress).

**`lua/plugins/colorscheme.lua`**
- Adds [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) with the `night` style, loaded at startup (`lazy = false`, priority 1000) and enables `termguicolors`.

**`lua/plugins/treesitter.lua`**
- Adds [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter), loaded at startup with `:TSUpdate` as the build step.
- Installs the `rust`, `lua`, `go`, `gomod`, and `gosum` parsers and starts tree-sitter highlighting for those filetypes via a `FileType` autocmd.

**`lua/plugins/treesitter-context.lua`**
- Adds [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context), loaded at startup.
- Keeps the enclosing scope's header (such as a function signature) pinned to the top of the window when it scrolls out of view, using `mode = "topline"` so the context follows the top visible line.

**`lua/plugins/neo-tree.lua`**
- Adds the Neo-tree file explorer, loaded at startup and opened automatically when Neovim starts.
- Roots the tree at the launched file's directory (current directory when no file is given) and reveals the file in the tree.
- Shows hidden (dot)files and gitignored files (e.g. `__pycache__`), so visibility is consistent everywhere.
- `Space` in the tree opens the selected file or toggles the directory under the cursor (with `nowait`, so it fires instantly).
- `l` opens the selected file or expands the folder under the cursor.
- `h` collapses the expanded folder under the cursor; on a file or a collapsed folder it collapses and focuses the parent folder (no-op at the root).
- `-` moves the cursor to the parent directory and collapses the directory you were in; at the root it is a no-op.
- `gg` moves the cursor to the root and collapses every directory, keeping the root expanded.
- Search (`/`) jumps the cursor to the first match while typing — folders and files whose name contains the term (case-insensitive).
- `C-n` / `C-p` cycle to the next/previous match while the search box is open, with wrap-around.
- Enter opens the match: files open in the editor, folders expand in place; the filter is cleared, the full tree is restored, and the tree cursor is on the match, centered at or above the middle of the window.
- Toggled with `<leader>e` or `:Neotree`.
- Files opened from Neo-tree do not replace special windows such as `terminal`, `aerial`, or `nofile` (`open_files_do_not_replace_types`).
- Refreshes the filesystem tree after shell commands (`ShellCmdPost`) and when Neovim regains focus (`FocusGained`).

**`lua/plugins/gitsigns.lua`**
- Adds [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) with staged signs enabled (`signs_staged_enable`), hunk actions, inline hunk preview, line blame, and a diff view (`diffthis`, split below-right).
- Mappings: `]h` / `[h` navigate hunks with wrap-around (including diff mode); `<leader>hs` stages the current hunk (then jumps to the next hunk) or the visual selection; `<leader>hr` resets the hunk; `<leader>hS` stages the buffer; `<leader>hu` undoes the last staged hunk; `<leader>hR` resets the buffer; `<leader>hp` previews the hunk inline; `<leader>hb` shows full blame for the line; `<leader>hd` toggles the diff view; `<leader>hD` diffs against `HEAD~`; `ih` selects the hunk in operator/visual mode.
- The diff view closes automatically when the current file has no unstaged hunks left, folds only untouched lines (6-line context) while keeping staged lines visible for unstaging, unfolds the main file when closed, and keeps line wrapping enabled in diff windows.
- Staging, resetting, staging buffer, undoing a staged hunk, and resetting the buffer refresh the Neo-tree file list.

**`lua/plugins/nvim-surround.lua`**
- Adds [nvim-surround](https://github.com/kylechui/nvim-surround) with default settings, lazy-loaded on `VeryLazy`.
- Mappings: `ys{motion}{char}` adds a surrounding pair, `cs{old}{new}` changes it, `ds{char}` deletes it.

**`lua/plugins/`**
- Contains individual plugin specifications, one file per plugin.

**`lazy-lock.json`**
- Records exact plugin versions and commits for reproducible installations.

---

**Philosophy:** Keep the configuration explicit, modular, and under version control. Add functionality only when needed.

