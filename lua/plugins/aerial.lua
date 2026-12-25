local outline_wins = {}
local dismissed_outlines = {}
local sync_scheduled = false

local function find_neo_tree_win()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == "neo-tree" then
            return win
        end
    end
end

local function is_outline_win(win)
    for _, entry in pairs(outline_wins) do
        if entry.win == win then
            return true
        end
    end
    return false
end

local function find_source_win(neo_win)
    local function is_source(win)
        if win == neo_win or is_outline_win(win) or vim.api.nvim_win_get_config(win).relative ~= "" then
            return false
        end
        local buf = vim.api.nvim_win_get_buf(win)
        local ft = vim.bo[buf].filetype
        return vim.bo[buf].buftype == "" and ft ~= "neo-tree" and ft ~= "aerial"
    end

    local current = vim.api.nvim_get_current_win()
    if is_source(current) then
        return current
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if is_source(win) then
            return win
        end
    end
end

local function set_placeholder(outline_win)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].buflisted = false
    vim.bo[buf].modifiable = false
    vim.api.nvim_win_set_buf(outline_win, buf)
end

local function balance_heights(neo_win, outline_win)
    if not vim.api.nvim_win_is_valid(neo_win) or not vim.api.nvim_win_is_valid(outline_win) then
        return
    end
    local total = vim.api.nvim_win_get_height(neo_win) + vim.api.nvim_win_get_height(outline_win)
    local half = math.floor(total / 2)
    vim.api.nvim_win_set_height(neo_win, half)
    vim.api.nvim_win_set_height(outline_win, total - half)
end

local function close_outline(neo_win)
    local entry = outline_wins[neo_win]
    if not entry then
        return
    end
    outline_wins[neo_win] = nil
    if entry.win and vim.api.nvim_win_is_valid(entry.win) then
        vim.api.nvim_win_close(entry.win, true)
    end
end

local function render_outline(neo_win)
    local entry = outline_wins[neo_win]
    if not entry then
        return
    end
    if not vim.api.nvim_win_is_valid(entry.win) or not vim.api.nvim_win_is_valid(entry.source_win) then
        return
    end
    local source_buf = vim.api.nvim_win_get_buf(entry.source_win)
    if vim.bo[source_buf].buftype ~= "" or vim.api.nvim_buf_get_name(source_buf) == "" then
        return
    end

    vim.api.nvim_win_set_var(entry.win, "aerial_set_width", true)
    require("aerial").open_in_win(entry.win, entry.source_win)
    balance_heights(neo_win, entry.win)
end

local function create_outline(neo_win, source_win)
    local new_win, scratch_buf
    vim.api.nvim_win_call(neo_win, function()
        vim.cmd("belowright new")
        new_win = vim.api.nvim_get_current_win()
        scratch_buf = vim.api.nvim_win_get_buf(new_win)
    end)
    set_placeholder(new_win)
    if scratch_buf and vim.api.nvim_buf_is_valid(scratch_buf) then
        vim.api.nvim_buf_delete(scratch_buf, { force = true })
    end
    outline_wins[neo_win] = { win = new_win, source_win = source_win }
    balance_heights(neo_win, new_win)
end

local function sync_outline()
    local neo_win = find_neo_tree_win()
    if not neo_win then
        return
    end
    local source_win = find_source_win(neo_win)
    if not source_win then
        close_outline(neo_win)
        return
    end
    local source_buf = vim.api.nvim_win_get_buf(source_win)
    if vim.bo[source_buf].buftype ~= "" or vim.api.nvim_buf_get_name(source_buf) == "" then
        close_outline(neo_win)
        return
    end
    if dismissed_outlines[neo_win] and dismissed_outlines[neo_win] ~= source_buf then
        dismissed_outlines[neo_win] = nil
    end
    if dismissed_outlines[neo_win] == source_buf then
        close_outline(neo_win)
        return
    end

    require("aerial").sync_load()
    require("aerial.backends").get(source_buf)
    if not require("aerial.data").has_symbols(source_buf) then
        close_outline(neo_win)
        return
    end

    local entry = outline_wins[neo_win]
    if entry and vim.api.nvim_win_is_valid(entry.win) then
        entry.source_win = source_win
        render_outline(neo_win)
    else
        create_outline(neo_win, source_win)
        render_outline(neo_win)
    end
end

local function schedule_sync()
    if sync_scheduled then
        return
    end
    sync_scheduled = true
    vim.schedule(function()
        sync_scheduled = false
        sync_outline()
    end)
end

local function focus_outline()
    local neo_win = find_neo_tree_win()
    if not neo_win then
        return
    end
    local entry = outline_wins[neo_win]
    if not entry or not vim.api.nvim_win_is_valid(entry.win) then
        dismissed_outlines[neo_win] = nil
        sync_outline()
        entry = outline_wins[neo_win]
    end
    if entry and vim.api.nvim_win_is_valid(entry.win) then
        vim.api.nvim_set_current_win(entry.win)
    end
end

return {
    {
        "stevearc/aerial.nvim",
        dependencies = {
            "nvim-treesitter/nvim-treesitter",
        },
        lazy = false,
        opts = {
            backends = { "lsp", "treesitter", "markdown", "asciidoc", "man" },
            layout = {
                resize_to_content = false,
            },
            filter_kind = {
                "Function",
                "Method",
                "Variable",
                "Constant",
            },
            post_add_all_symbols = function(bufnr, items, ctx)
                schedule_sync()
                return items
            end,
        },
        config = function(_, opts)
            require("aerial").setup(opts)
            vim.keymap.set("n", "<leader>o", function()
                require("aerial").sync_load()
                focus_outline()
            end, { desc = "Focus outline" })
            vim.api.nvim_create_autocmd("FileType", {
                pattern = "neo-tree",
                callback = function()
                    schedule_sync()
                end,
            })
            vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "FileType" }, {
                callback = function()
                    schedule_sync()
                end,
            })
            vim.api.nvim_create_autocmd("VimResized", {
                callback = function()
                    for neo_win, entry in pairs(outline_wins) do
                        balance_heights(neo_win, entry.win)
                    end
                end,
            })
            vim.api.nvim_create_autocmd("WinClosed", {
                callback = function(args)
                    local closed = tonumber(args.match)
                    for neo_win, entry in pairs(outline_wins) do
                        if closed == neo_win then
                            outline_wins[neo_win] = nil
                            dismissed_outlines[neo_win] = nil
                            if entry.win ~= closed and vim.api.nvim_win_is_valid(entry.win) then
                                vim.api.nvim_win_close(entry.win, true)
                            end
                            break
                        elseif closed == entry.win then
                            outline_wins[neo_win] = nil
                            if vim.api.nvim_win_is_valid(entry.source_win) then
                                dismissed_outlines[neo_win] = vim.api.nvim_win_get_buf(entry.source_win)
                            end
                            break
                        end
                    end
                end,
            })
        end,
    },
}
