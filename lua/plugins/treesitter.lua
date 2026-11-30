return {
    {
        "nvim-treesitter/nvim-treesitter",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            require("nvim-treesitter").install({ "rust", "lua", "go", "gomod", "gosum" })
            vim.api.nvim_create_autocmd("FileType", {
                pattern = { "rust", "lua", "go", "gomod", "gosum" },
                callback = function() vim.treesitter.start() end,
            })
        end,
    },
}
