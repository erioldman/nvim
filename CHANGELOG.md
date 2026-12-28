# Changelog

All notable changes to this Neovim configuration will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Indentation with 4 spaces instead of tabs (`expandtab`, `shiftwidth`, `tabstop`, `softtabstop` all set to 4) plus `smartindent`.
- [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) colorscheme (`night` style), loaded at startup with `termguicolors` enabled.
- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) for tree-sitter syntax highlighting: installs the `rust`, `lua`, `go`, `gomod`, and `gosum` parsers (`:TSUpdate` as the build step) and starts highlighting for those filetypes via a `FileType` autocmd.
- Rust language server (`rust_analyzer`) enabled via nvim-lspconfig.
- Go language server (`gopls`) enabled via nvim-lspconfig.
- `<leader>d` opens the full diagnostic message for the line under the cursor (`vim.diagnostic.open_float`).
- [auto-save.nvim](https://github.com/okuuva/auto-save.nvim) saves modified buffers automatically when leaving insert mode or on text change (`InsertLeave`, `TextChanged`).
- [autoclose.nvim](https://github.com/m4xshen/autoclose.nvim) inserts matching closing brackets and quotes automatically, lazy-loaded on `InsertEnter`, with `pair_spaces` enabled.
- Neo-tree tree navigation: `l` opens the selected file or expands the folder under the cursor; `h` collapses the expanded folder under the cursor — on a file or collapsed folder it collapses and focuses the parent folder (no-op at the root).
- [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) with staged signs, hunk actions, inline hunk preview, blame, and a diff view (`diffthis` split): `]h`/`[h` navigate hunks with wrap-around, `<leader>hs` stages the current hunk and jumps to the next, `<leader>hr` resets the hunk, `<leader>hS` stages the buffer, `<leader>hu` undoes the last staged hunk, `<leader>hR` resets the buffer, `<leader>hp` previews the hunk inline, `<leader>hb` shows line blame, `<leader>hd` toggles the diff view, `<leader>hD` diffs against `HEAD~`, and `ih` selects a hunk.
- Gitsigns diff view: closes automatically when no unstaged hunks remain in the file, folds only untouched lines (6-line context) while keeping staged lines visible for unstaging, unfolds the main file when closed, and keeps line wrapping enabled in diff windows.
- [aerial.nvim](https://github.com/stevearc/aerial.nvim) outline panel below Neo-tree sharing the left sidebar 50/50 in height: stays closed on files without symbols, reopens/focuses with `<leader>o`, closes with `q`, and uses aerial's default outline keymaps.
- Neo-tree: files opened from the tree do not replace special windows (`terminal`, `Trouble`, `qf`, `edgy`, `aerial`, `nofile`), and the filesystem tree refreshes on `ShellCmdPost` and `FocusGained`.
- [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context): keeps the enclosing scope's header (e.g. a function signature) pinned at the top of the window when scrolled out of view, following the top visible line (`mode = "topline"`).

### Changed

- `Esc` in Normal mode now also dismisses floating windows (hover, diagnostics) before clearing the search highlight.
- Diagnostics show inline as virtual text with spacing 2, sorted by worst severity first (`severity_sort`).
- Updated `lazy-lock.json`: refreshed the pinned commit for nvim-lspconfig.
- Updated `lazy-lock.json`: refreshed the pinned commit for nvim-treesitter.
- Updated `lazy-lock.json`: added the autoclose.nvim pin and refreshed the pinned commits for nvim-web-devicons and tokyonight.
- Updated `lazy-lock.json`: added aerial.nvim and gitsigns.nvim pins and refreshed the pinned commits for nvim-lspconfig, nvim-treesitter, nvim-web-devicons, and tokyonight.
- Updated `lazy-lock.json`: added the nvim-treesitter-context pin.

## [0.6.0] - 2026-11-28

### Added

- Neo-tree tree navigation: `-` moves the cursor to the parent directory and collapses the directory you were in (repeated presses fold the tree up level by level; no-op at the root). `gg` moves the cursor to the root and collapses every directory, keeping the root expanded.
- Hybrid line numbers in editing windows: the cursor line shows its absolute number, all other lines show their distance to the cursor (`number` + `relativenumber`).

## [0.5.0] - 2026-11-25

### Added

- Neo-tree search navigation: while typing in the search box (`/`), the cursor jumps to the first match — folders and files whose name contains the term (case-insensitive) — instead of only files.
- `C-n` and `C-p` cycle to the next/previous match while the search box is still open (wrapping around, focus stays in the input).
- Enter on a search match opens it: files open in the editor, folder matches expand in place. In both cases the filter is cleared, the full tree is restored, and the tree cursor is placed on the match, centered at or above the vertical middle of the window.

### Fixed

- Opening a search match no longer loses the tree cursor to a pending debounced filter refresh; the pending navigation is neutralized before the match is opened and revealed.

## [0.4.0] - 2026-11-25

### Added

- [nvim-surround](https://github.com/kylechui/nvim-surround) for adding, changing, and deleting surrounding pairs (`ys`, `cs`, `ds`), lazy-loaded on `VeryLazy` with default settings.

## [0.3.1] - 2026-11-24

### Changed

- Neo-tree shows gitignored files too (`hide_gitignored = false`), so items like `__pycache__` are visible consistently in root and child folders instead of being filtered by gitignore rules.

### Added

- Long lines wrap at word boundaries (`wrap`, `linebreak`), and `h`/`l` move across line boundaries (`whichwrap`).

## [0.3.0] - 2026-11-22

### Added

- Space as the leader key (`mapleader`).
- `<leader>e` keymap toggling (hiding/unhiding) the Neo-tree window.
- `Space` in the Neo-tree window opens the selected file or toggles the directory under the cursor (`nowait`, so it responds instantly).
- Hidden (dot)files are always shown in Neo-tree.

### Changed

- Neo-tree roots itself at the launched file's directory when Neovim is started with a file (current directory otherwise) and reveals the opened file in the tree.

## [0.2.1] - 2026-11-21

### Changed

- Neo-tree now opens automatically when Neovim starts via a `VimEnter` autocmd.

## [0.2.0] - 2026-11-21

### Added

- [neo-tree.nvim](https://github.com/nvim-neo-tree/neo-tree.nvim) file explorer (v3.x), loaded at startup and toggled with `:Neotree`.
- Dependencies for Neo-tree: [plenary.nvim](https://github.com/nvim-lua/plenary.nvim), [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons), and [nui.nvim](https://github.com/MunifTanjim/nui.nvim).

### Changed

- Updated `lazy-lock.json` with pinned versions for Neo-tree and its dependencies.

## [0.1.0] - Initial release

### Added

- Initial configuration built on [lazy.nvim](https://github.com/folke/lazy.nvim) plugin manager.
- [blink.cmp](https://github.com/Saghen/blink.cmp) completion engine with LSP capabilities integration.
- LSP support via [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) with the Ruff language server for Python.
- Tool management via [mason.nvim](https://github.com/mason-org/mason.nvim) and [mason-lspconfig.nvim](https://github.com/mason-org/mason-lspconfig.nvim).
- System clipboard integration (`unnamedplus`).
- `Esc` in Normal mode clears search highlights.
