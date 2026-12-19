local map = vim.keymap.set

-- Insert mode navigation
map("i", "<C-b>", "<ESC>^i", { desc = "move beginning of line" })
map("i", "<C-e>", "<End>", { desc = "move end of line" })
map("i", "<C-h>", "<Left>", { desc = "move left" })
map("i", "<C-l>", "<Right>", { desc = "move right" })
map("i", "<C-j>", "<Down>", { desc = "move down" })
map("i", "<C-k>", "<Up>", { desc = "move up" })

-- Window navigation
map("n", "<C-h>", "<C-w>h", { desc = "switch window left" })
map("n", "<C-l>", "<C-w>l", { desc = "switch window right" })
map("n", "<C-j>", "<C-w>j", { desc = "switch window down" })
map("n", "<C-k>", "<C-w>k", { desc = "switch window up" })

-- General
map("n", "<Esc>", "<cmd>noh<CR>", { desc = "general clear highlights" })
map("n", "<C-s>", "<cmd>w<CR>", { desc = "general save file" })
map("n", "<C-c>", "<cmd>%y+<CR>", { desc = "general copy whole file" })

-- Leader keys are grouped by first letter; group names live in the which-key spec

-- <leader>u: UI toggles
map("n", "<leader>un", "<cmd>set nu!<CR>", { desc = "toggle line numbers" })
map("n", "<leader>ur", "<cmd>set rnu!<CR>", { desc = "toggle relative numbers" })
map("n", "<leader>ud", "<cmd>Alpha<CR>", { desc = "dashboard" })
map("n", "<leader>uc", "<cmd>Telescope colorscheme enable_preview=true<CR>", { desc = "colorscheme picker" })

-- <leader>b: buffers
map("n", "<leader>bn", "<cmd>enew<CR>", { desc = "new buffer" })
map("n", "<leader>bx", "<cmd>bd<CR>", { desc = "close buffer" })
map("n", "<tab>", "<cmd>bnext<CR>", { desc = "buffer goto next" })
map("n", "<S-tab>", "<cmd>bprevious<CR>", { desc = "buffer goto prev" })

-- Comment
map("n", "<leader>/", "gcc", { desc = "toggle comment", remap = true })
map("v", "<leader>/", "gc", { desc = "toggle comment", remap = true })

-- <leader>e: file explorer
map("n", "<leader>e", "<cmd>NvimTreeFocus<CR>", { desc = "focus file explorer" })
map("n", "<leader>E", "<cmd>NvimTreeToggle<CR>", { desc = "toggle file explorer" })

-- <leader>f: find (telescope)
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "files" })
map("n", "<leader>fa", "<cmd>Telescope find_files follow=true no_ignore=true hidden=true<CR>", { desc = "all files (incl. hidden)" })
map("n", "<leader>fw", "<cmd>Telescope live_grep<CR>", { desc = "word (live grep)" })
map("n", "<leader>fb", "<cmd>Telescope buffers<CR>", { desc = "buffers" })
map("n", "<leader>fo", "<cmd>Telescope oldfiles<CR>", { desc = "recent files" })
map("n", "<leader>fr", "<cmd>Telescope resume<CR>", { desc = "reopen last search" })
map("n", "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>", { desc = "symbols in this file" })
map("n", "<leader>fz", "<cmd>Telescope current_buffer_fuzzy_find<CR>", { desc = "in current buffer" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<CR>", { desc = "help pages" })
map("n", "<leader>fm", "<cmd>Telescope marks<CR>", { desc = "marks" })

-- <leader>g: git
map("n", "<leader>gc", "<cmd>Telescope git_commits<CR>", { desc = "commits" })
map("n", "<leader>gs", "<cmd>Telescope git_status<CR>", { desc = "status" })
map("n", "<leader>gg", function()
    vim.cmd.tabnew()
    local buf = vim.api.nvim_get_current_buf()
    vim.fn.jobstart({ "lazygit" }, {
        term = true,
        on_exit = function()
            vim.cmd.bdelete({ buf, bang = true })
            vim.cmd.checktime() -- reload files lazygit changed
        end,
    })
    vim.cmd.startinsert()
end, { desc = "lazygit" })

-- Terminal
map("t", "<C-x>", "<C-\\><C-N>", { desc = "terminal escape terminal mode" })

-- <leader>t: terminals (vim's built-in term)
map("n", "<leader>th", "<cmd>split | terminal<CR>", { desc = "horizontal terminal" })
map("n", "<leader>tv", "<cmd>vsplit | terminal<CR>", { desc = "vertical terminal" })

-- <leader>?: cheatsheet of every keymap
map("n", "<leader>?", "<cmd>WhichKey<CR>", { desc = "all keymaps" })
