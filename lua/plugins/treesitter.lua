return {
    {
        "nvim-treesitter/nvim-treesitter",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            require("nvim-treesitter").install({ "rust", "lua" })
            vim.api.nvim_create_autocmd("FileType", {
                pattern = { "rust", "lua" },
                callback = function() vim.treesitter.start() end,
            })
        end,
    },
}
