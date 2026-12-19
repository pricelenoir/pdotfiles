return {
    signs = {
        delete = { text = "󰍵" },
        changedelete = { text = "󱕖" },
    },
    on_attach = function(bufnr)
        local gs = require("gitsigns")
        local function map(mode, key, fn, desc)
            vim.keymap.set(mode, key, fn, { buffer = bufnr, desc = desc })
        end
        -- In diff mode, keep vim's own ]c and [c
        local function jump(key, direction)
            return function()
                if vim.wo.diff then vim.cmd.normal({ key, bang = true }) else gs.nav_hunk(direction) end
            end
        end
        map("n", "]c", jump("]c", "next"), "next git change")
        map("n", "[c", jump("[c", "prev"), "previous git change")
        map("n", "<leader>gp", gs.preview_hunk, "preview change")
        map("n", "<leader>ga", gs.stage_hunk, "stage/unstage change")
        map("n", "<leader>gr", gs.reset_hunk, "undo change")
    end,
}
