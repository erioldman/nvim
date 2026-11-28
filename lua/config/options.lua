-- Use the system clipboard for all yanks/pastes
vim.opt.clipboard = "unnamedplus"

-- Wrap long lines at word boundaries
vim.opt.wrap = true
vim.opt.linebreak = true

-- Let h/l cross line boundaries (h at line start goes to end of previous line, l at line end goes to start of next)
vim.opt.whichwrap:append("h,l")

-- Hybrid line numbers: absolute on the cursor line, relative everywhere else
vim.opt.number = true
vim.opt.relativenumber = true

-- Indentation: 4 spaces instead of tabs
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.smartindent = true

