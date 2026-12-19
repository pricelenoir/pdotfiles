local M = {}
local map = vim.keymap.set

-- export on_attach & capabilities
M.on_attach = function(client, bufnr)
    local function opts(desc)
        return { buffer = bufnr, desc = desc }
    end

    map("n", "gD", vim.lsp.buf.declaration, opts("Go to declaration"))
    map("n", "gd", vim.lsp.buf.definition, opts("Go to definition"))
    map("n", "K", function() vim.lsp.buf.hover({ border = "rounded" }) end, opts("Hover documentation"))
    -- References, implementation, rename, code action, type definition: nvim's built-in grr/gri/grn/gra/grt

    -- <leader>l: LSP
    map("n", "<leader>lr", vim.lsp.buf.rename, opts("rename symbol"))
    map({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, opts("code action"))
    map("n", "<leader>lf", function()
        vim.lsp.buf.format({ async = true })
    end, opts("format buffer"))
    map("n", "<leader>lt", vim.lsp.buf.type_definition, opts("type definition"))
    map("n", "<leader>ls", function() vim.lsp.buf.signature_help({ border = "rounded" }) end, opts("signature help"))
    map("n", "<leader>ld", vim.diagnostic.setloclist, opts("diagnostics list"))
    map("n", "<leader>lwa", vim.lsp.buf.add_workspace_folder, opts("add workspace folder"))
    map("n", "<leader>lwr", vim.lsp.buf.remove_workspace_folder, opts("remove workspace folder"))
    map("n", "<leader>lwl", function()
        print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, opts("list workspace folders"))

    if client.name == "clangd" then
        map("n", "<leader>lh", "<cmd>LspClangdSwitchSourceHeader<CR>", opts("switch source/header"))
    end
end

-- disable semanticTokens
M.on_init = function(client, _)
    if vim.fn.has("nvim-0.11") ~= 1 then
        if client.supports_method("textDocument/semanticTokens") then
            client.server_capabilities.semanticTokensProvider = nil
        end
    else
        if client:supports_method("textDocument/semanticTokens") then
            client.server_capabilities.semanticTokensProvider = nil
        end
    end
end

M.capabilities = vim.lsp.protocol.make_client_capabilities()

M.capabilities.textDocument.completion.completionItem = {
    documentationFormat = { "markdown", "plaintext" },
    snippetSupport = true,
    preselectSupport = true,
    insertReplaceSupport = true,
    labelDetailsSupport = true,
    deprecatedSupport = true,
    commitCharactersSupport = true,
    tagSupport = { valueSet = { 1 } },
    resolveSupport = {
        properties = {
            "documentation",
            "detail",
            "additionalTextEdits",
        },
    },
}

M.defaults = function()
    -- Diagnostic configuration
    vim.diagnostic.config({
        virtual_text = {
            prefix = "●",
        },
        signs = {
            text = {
                [vim.diagnostic.severity.ERROR] = "󰅚 ",
                [vim.diagnostic.severity.WARN] = "󰀪 ",
                [vim.diagnostic.severity.HINT] = "󰌶 ",
                [vim.diagnostic.severity.INFO] = " ",
            },
            numhl = {
                [vim.diagnostic.severity.ERROR] = "DiagnosticSignError",
                [vim.diagnostic.severity.WARN] = "DiagnosticSignWarn",
                [vim.diagnostic.severity.HINT] = "DiagnosticSignHint",
                [vim.diagnostic.severity.INFO] = "DiagnosticSignInfo",
            },
        },
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
            border = "rounded",
            source = "always",
        },
    })

    -- Pausing on a line shows its full messages, unless a popup such as hover is already open
    vim.api.nvim_create_autocmd("CursorHold", {
        callback = function()
            for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                if vim.api.nvim_win_get_config(win).focusable and vim.api.nvim_win_get_config(win).relative ~= "" then return end
            end
            vim.diagnostic.open_float({ scope = "line", focus = false })
        end,
    })

    vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
            M.on_attach(vim.lsp.get_client_by_id(args.data.client_id), args.buf)
        end,
    })

    local lua_lsp_settings = {
        Lua = {
            runtime = { version = "LuaJIT" },
            diagnostics = {
                globals = { "vim" },
            },
            workspace = {
                library = {
                    vim.fn.expand("$VIMRUNTIME/lua"),
                    vim.fn.stdpath("data") .. "/lazy/lazy.nvim/lua/lazy",
                    "${3rd}/luv/library",
                },
            },
        },
    }

    -- Use new vim.lsp.config API for Neovim 0.11+
    vim.lsp.config("*", { capabilities = M.capabilities, on_init = M.on_init })
    vim.lsp.config("lua_ls", { settings = lua_lsp_settings })
    vim.lsp.enable("lua_ls")

    -- Ruff already reports unused code, so ask pyright for deprecation tags only.
    -- Its disableTaggedHints setting has no effect with nvim's pull diagnostics.
    vim.lsp.config("pyright", {
        capabilities = {
            textDocument = {
                publishDiagnostics = { tagSupport = { valueSet = { vim.lsp.protocol.DiagnosticTag.Deprecated } } },
            },
        },
    })
end

return M
