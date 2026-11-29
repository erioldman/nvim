vim.lsp.config("*", {
    capabilities = require("blink.cmp").get_lsp_capabilities(),
})

vim.lsp.enable("ruff")
vim.lsp.enable("rust_analyzer")

