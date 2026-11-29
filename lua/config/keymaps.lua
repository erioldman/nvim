-- Esc: dismiss floating windows (hover, diagnostics), then clear search highlight
vim.keymap.set("n", "<Esc>", function()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_config(win).relative ~= "" then
            vim.api.nvim_win_close(win, false)
        end
    end
    vim.cmd.nohlsearch()
end, { desc = "Dismiss floats and search highlight" })

-- Toggle file tree
vim.keymap.set("n", "<leader>e", "<cmd>Neotree toggle<cr>")

-- Full diagnostic message for the line under the cursor
vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "Show diagnostic" })

