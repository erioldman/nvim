vim.lsp.config("*", {
    capabilities = require("blink.cmp").get_lsp_capabilities(),
})

vim.lsp.enable("ruff")
vim.lsp.enable("rust_analyzer")
vim.lsp.enable("gopls")

-- Show diagnostic messages inline, worst severity first
vim.diagnostic.config({
    virtual_text = { spacing = 2 },
    severity_sort = true,
})

