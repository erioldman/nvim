local had_unstaged_hunks = {}
local update_hook_installed = false
local fold_generation = 0
local active_fold_wins = {}

local function working_cache(bufnr)
    local bcache = require("gitsigns.cache").cache[bufnr]
    if not bcache then
        return nil
    end
    if vim.bo[bufnr].buftype ~= "" then
        return nil
    end
    local name = vim.api.nvim_buf_get_name(bufnr)
    if name == "" or vim.startswith(name, "gitsigns://") or vim.startswith(name, "fugitive://") then
        return nil
    end
    return bcache
end

local function is_diff_base_buffer(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    return vim.startswith(name, "gitsigns://")
        or vim.startswith(name, "gitsigns-index://")
        or vim.startswith(name, "gitsigns-blob://")
end

local FOLD_CONTEXT = 6

local function apply_fold_ranges(levels, ranges)
    local max = #levels
    for _, range in ipairs(ranges) do
        local first = math.max(range[1] - FOLD_CONTEXT, 1)
        local last = math.min(range[2] + FOLD_CONTEXT, max)
        for lnum = first, last do
            levels[lnum] = 0
        end
    end
    -- Keep isolated untouched lines visible, matching diff folding.
    local lnum = 1
    while lnum <= max do
        if levels[lnum] == 1 then
            local start = lnum
            while lnum <= max and levels[lnum] == 1 do
                lnum = lnum + 1
            end
            if lnum - start < 2 then
                levels[start] = 0
            end
        else
            lnum = lnum + 1
        end
    end
end

local function map_to_base(lnum, indices, base_count)
    local shift = 0
    for _, idx in ipairs(indices) do
        local sa, ca, sb, cb = idx[1], idx[2], idx[3], idx[4]
        if cb > 0 and lnum >= sb and lnum <= sb + cb - 1 then
            return nil
        end
        local base_after = ca > 0 and (sa + ca) or (sa + 1)
        local work_after = cb > 0 and (sb + cb) or (sb + 1)
        if lnum >= work_after then
            shift = work_after - base_after
        else
            break
        end
    end
    local mapped = lnum - shift
    if mapped < 1 or mapped > base_count then
        return nil
    end
    return mapped
end

local function build_fold_levels(work_buf, base_buf, bcache)
    local work_count = vim.api.nvim_buf_line_count(work_buf)
    local base_count = vim.api.nvim_buf_line_count(base_buf)
    local base_lines = vim.api.nvim_buf_get_lines(base_buf, 0, -1, false)
    local work_lines = vim.api.nvim_buf_get_lines(work_buf, 0, -1, false)
    local indices = vim.diff(table.concat(base_lines, "\n") .. "\n", table.concat(work_lines, "\n") .. "\n", {
        result_type = "indices",
    })

    local work_ranges = {}
    local base_ranges = {}
    for _, idx in ipairs(indices) do
        local sa, ca, sb, cb = idx[1], idx[2], idx[3], idx[4]
        if cb > 0 then
            work_ranges[#work_ranges + 1] = { sb, sb + cb - 1 }
        else
            local pos = math.min(math.max(sb, 1), work_count)
            work_ranges[#work_ranges + 1] = { pos, pos }
        end
        if ca > 0 then
            base_ranges[#base_ranges + 1] = { sa, sa + ca - 1 }
        else
            local pos = math.min(math.max(sa + 1, 1), base_count)
            base_ranges[#base_ranges + 1] = { pos, pos }
        end
    end

    for _, hunk in ipairs(bcache.hunks_staged or {}) do
        local start = math.min(math.max(hunk.added.start, 1), work_count)
        local last = math.min(start + math.max(hunk.added.count, 1) - 1, work_count)
        work_ranges[#work_ranges + 1] = { start, last }
        local first_mapped, last_mapped
        for lnum = start, last do
            local mapped = map_to_base(lnum, indices, base_count)
            if mapped then
                first_mapped = first_mapped and math.min(first_mapped, mapped) or mapped
                last_mapped = last_mapped and math.max(last_mapped, mapped) or mapped
            end
        end
        if first_mapped then
            base_ranges[#base_ranges + 1] = { first_mapped, last_mapped }
        end
    end

    local work_levels = {}
    for lnum = 1, work_count do
        work_levels[lnum] = 1
    end
    local base_levels = {}
    for lnum = 1, base_count do
        base_levels[lnum] = 1
    end
    apply_fold_ranges(work_levels, work_ranges)
    apply_fold_ranges(base_levels, base_ranges)

    return work_levels, base_levels
end

local function is_our_foldexpr(expr)
    return vim.startswith(expr, "get(b:gitsigns_diff_fold_levels")
end

local function reset_fold_window(win)
    if not vim.api.nvim_win_is_valid(win) then
        return
    end
    local wo = vim.wo[win]
    if not is_our_foldexpr(wo.foldexpr) then
        return
    end
    local buf = vim.api.nvim_win_get_buf(win)
    vim.b[buf].gitsigns_diff_fold_levels = nil
    wo.foldexpr = ""
    if wo.foldmethod == "expr" then
        wo.foldmethod = "manual"
    end
    vim.api.nvim_win_call(win, function()
        pcall(vim.cmd, "normal! zE")
    end)
end

local function apply_fold_levels(win, levels)
    fold_generation = fold_generation + 1
    local buf = vim.api.nvim_win_get_buf(win)
    vim.b[buf].gitsigns_diff_fold_levels = levels
    vim.wo[win].foldexpr = ("get(b:gitsigns_diff_fold_levels, v:lnum - 1, 0) + 0 * %d"):format(fold_generation)
    if vim.wo[win].foldmethod ~= "expr" then
        vim.wo[win].foldmethod = "expr"
    end
    vim.wo[win].wrap = true
    vim.wo[win].linebreak = true
    active_fold_wins[win] = true
end

local refresh_scheduled = false
local refresh_diff_folds
local watched_base_bufs = {}

local function schedule_refresh_diff_folds()
    if refresh_scheduled then
        return
    end
    refresh_scheduled = true
    vim.schedule(function()
        refresh_scheduled = false
        refresh_diff_folds()
    end)
end

local function watch_base_buffer(bufnr)
    if watched_base_bufs[bufnr] then
        return
    end
    local ok = vim.api.nvim_buf_attach(bufnr, false, {
        on_lines = function()
            schedule_refresh_diff_folds()
        end,
        on_reload = function()
            schedule_refresh_diff_folds()
        end,
        on_detach = function()
            watched_base_bufs[bufnr] = nil
        end,
    })
    if ok then
        watched_base_bufs[bufnr] = true
    end
end

refresh_diff_folds = function()
    local seen = {}
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
        local diff_wins = {}
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
            if vim.wo[win].diff then
                diff_wins[#diff_wins + 1] = win
            end
        end
        for _, work_win in ipairs(diff_wins) do
            local work_buf = vim.api.nvim_win_get_buf(work_win)
            local bcache = working_cache(work_buf)
            if bcache then
                for _, base_win in ipairs(diff_wins) do
                    if base_win ~= work_win then
                        local base_buf = vim.api.nvim_win_get_buf(base_win)
                        if is_diff_base_buffer(base_buf) then
                            watch_base_buffer(base_buf)
                            local work_levels, base_levels = build_fold_levels(work_buf, base_buf, bcache)
                            apply_fold_levels(work_win, work_levels)
                            apply_fold_levels(base_win, base_levels)
                            seen[work_win] = true
                            seen[base_win] = true
                        end
                    end
                end
            end
        end
    end
    for win in pairs(active_fold_wins) do
        if not seen[win] then
            if vim.api.nvim_win_is_valid(win) then
                reset_fold_window(win)
            end
            active_fold_wins[win] = nil
        end
    end
end

local function diff_view_windows(bufnr)
    local wins = {}
    local unified = require("gitsigns.unified")
    for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
        if unified.get_view(win) then
            wins[#wins + 1] = win
        end
    end

    local bcache = require("gitsigns.cache").cache[bufnr]
    if not bcache then
        return wins
    end
    local git_obj = bcache.git_obj
    local repo = git_obj.repo
    local relpath = git_obj.relpath
    if not repo or not relpath then
        return wins
    end

    local prefix = "gitsigns://" .. repo.gitdir .. "//"
    local suffix = ":" .. relpath
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
            if vim.wo[win].diff then
                local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
                if vim.startswith(name, prefix) and vim.endswith(name, suffix) then
                    wins[#wins + 1] = win
                end
            end
        end
    end
    return wins
end

local function unfold_windows(bufnr)
    for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
        if vim.api.nvim_win_is_valid(win) then
            local wo = vim.wo[win]
            vim.b[bufnr].gitsigns_diff_fold_levels = nil
            if is_our_foldexpr(wo.foldexpr) then
                wo.foldexpr = ""
            end
            vim.api.nvim_win_call(win, function()
                if vim.wo.foldmethod ~= "manual" then
                    vim.wo.foldmethod = "manual"
                end
                pcall(vim.cmd, "normal! zE")
                vim.wo.foldenable = true
            end)
            active_fold_wins[win] = nil
        end
    end
end

local function close_diff_view(bufnr)
    local unified = require("gitsigns.unified")
    local closed_split = false
    for _, win in ipairs(diff_view_windows(bufnr)) do
        if unified.get_view(win) then
            unified.close(win)
        else
            closed_split = true
            pcall(vim.api.nvim_win_close, win, true)
        end
    end
    if closed_split then
        unfold_windows(bufnr)
    end
end

local function install_update_hook()
    if update_hook_installed then
        return
    end
    update_hook_installed = true
    require("gitsigns.manager").on_update(function(ctx)
        local bufnr = ctx.bufnr
        local bcache = working_cache(bufnr)
        if not bcache then
            return
        end
        local hunks = ctx.bcache and ctx.bcache.hunks
        if not hunks then
            return
        end
        local has_unstaged = #hunks > 0
        if had_unstaged_hunks[bufnr] and not has_unstaged then
            vim.schedule(function()
                close_diff_view(bufnr)
            end)
        end
        had_unstaged_hunks[bufnr] = has_unstaged
        schedule_refresh_diff_folds()
    end)
    vim.api.nvim_create_autocmd("DiffUpdated", {
        callback = function()
            schedule_refresh_diff_folds()
        end,
    })
    vim.api.nvim_create_autocmd({ "BufWinEnter", "BufEnter", "WinEnter" }, {
        callback = function()
            local win = vim.api.nvim_get_current_win()
            if not is_our_foldexpr(vim.wo[win].foldexpr) then
                return
            end
            local buf = vim.api.nvim_win_get_buf(win)
            local diff = vim.wo[win].diff
            if diff and (working_cache(buf) or is_diff_base_buffer(buf)) then
                return
            end
            reset_fold_window(win)
        end,
    })
end

return {
    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            signs = {
                add = { text = "▎" },
                change = { text = "▎" },
                delete = { text = "" },
                topdelete = { text = "" },
                changedelete = { text = "▎" },
                untracked = { text = "▎" },
            },
            signs_staged_enable = true,
            current_line_blame = false,
            diffthis = { split = "belowright" },
            on_attach = function(buffer)
                local gs = package.loaded.gitsigns

            install_update_hook()

            local function map(mode, l, r, desc)
                vim.keymap.set(mode, l, r, { buffer = buffer, desc = "Git: " .. desc })
            end

            local function refresh_neotree()
                vim.schedule(function()
                    pcall(function()
                        require("neo-tree.sources.manager").refresh("filesystem")
                    end)
                end)
            end

            local function diff_hunk_positions()
                local win = vim.api.nvim_get_current_win()
                local cur_buf = vim.api.nvim_win_get_buf(win)
                local other_buf
                for _, w in ipairs(vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(win))) do
                    if w ~= win and vim.wo[w].diff and vim.api.nvim_win_get_buf(w) ~= cur_buf then
                        other_buf = vim.api.nvim_win_get_buf(w)
                        break
                    end
                end
                if not other_buf then
                    return {}
                end
                local cur = vim.api.nvim_buf_get_lines(cur_buf, 0, -1, false)
                local other = vim.api.nvim_buf_get_lines(other_buf, 0, -1, false)
                local indices = vim.diff(table.concat(other, "\n") .. "\n", table.concat(cur, "\n") .. "\n", {
                    result_type = "indices",
                })
                local max_line = math.max(#cur, 1)
                local positions = {}
                for _, idx in ipairs(indices) do
                    positions[#positions + 1] = math.max(1, math.min(idx[3], max_line))
                end
                return positions
            end

            local function diff_nav(direction)
                local cmd = direction > 0 and "]c" or "[c"
                local line = vim.api.nvim_win_get_cursor(0)[1]
                pcall(vim.cmd.normal, { cmd, bang = true })
                if vim.api.nvim_win_get_cursor(0)[1] ~= line then
                    return
                end
                local positions = diff_hunk_positions()
                if #positions == 0 then
                    return
                end
                local target = direction > 0 and positions[1] or positions[#positions]
                local _, col = vim.fn.getline(target):find("^%s*")
                vim.api.nvim_win_set_cursor(0, { target, col or 0 })
            end

            map("n", "]h", function()
                if vim.wo.diff then
                    diff_nav(1)
                else
                    gs.nav_hunk("next", { wrap = true })
                end
            end, "next hunk")
            map("n", "[h", function()
                if vim.wo.diff then
                    diff_nav(-1)
                else
                    gs.nav_hunk("prev", { wrap = true })
                end
            end, "prev hunk")
            map({ "n", "v" }, "<leader>hs", function()
                if vim.fn.mode():match("^[vV\22]") then
                    gs.stage_hunk()
                    refresh_neotree()
                    return
                end
                local before = #(gs.get_hunks() or {})
                gs.stage_hunk(nil, nil, function()
                    vim.schedule(function()
                        refresh_neotree()
                        local after = #(gs.get_hunks() or {})
                        if after >= before then
                            return
                        end
                        if after == 0 then
                            close_diff_view(buffer)
                            return
                        end
                        if vim.api.nvim_get_current_buf() == buffer then
                            gs.nav_hunk("next", { wrap = true })
                        end
                    end)
                end)
            end, "stage hunk")
            map({ "n", "v" }, "<leader>hr", function() gs.reset_hunk(); refresh_neotree() end, "reset hunk")
            map("n", "<leader>hS", function() gs.stage_buffer(); refresh_neotree() end, "stage buffer")
            map("n", "<leader>hu", function() gs.undo_stage_hunk(); refresh_neotree() end, "undo stage hunk")
            map("n", "<leader>hR", function() gs.reset_buffer(); refresh_neotree() end, "reset buffer")
            map({ "n", "v" }, "<leader>hp", gs.preview_hunk_inline, "preview hunk")
            map("n", "<leader>hb", function()
                gs.blame_line({ full = true })
            end, "blame line")
            map("n", "<leader>hd", function()
                if #diff_view_windows(buffer) > 0 then
                    close_diff_view(buffer)
                else
                    gs.diffthis()
                end
            end, "diff this")
            map("n", "<leader>hD", function()
                gs.diffthis("~")
            end, "diff this ~")
            map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "inside hunk")
        end,
    },
},
}
