return {
    -- nvim-lspconfig
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            local servers = {
                "clangd",
                "lua_ls",
                "marksman",
                "lemminx",
            }
            for _, server in ipairs(servers) do
                local ok, err = pcall(require, "settings.plugins.lsp." .. server)
                if not ok then
                    vim.notify(
                        "Failed to load LSP config for: " .. server .. "\n" .. err,
                        vim.log.levels.ERROR
                    )
                end
            end
        end,
    },

    -- jdtls (特殊)
    {
        "neovim/nvim-lspconfig",
        ft = "java",
        config = function()
            local ok, err = pcall(require, "settings.plugins.lsp.jdtls")
            if not ok then
                vim.notify(
                    "Failed to load LSP config for: jdtls\n" .. err,
                    vim.log.levels.ERROR
                )
            end
        end,
    },

    -- mason.nvim
    {
        "williamboman/mason.nvim",
        build = ":MasonUpdate",
        config = true,
    },

    -- mason-lspconfig.nvim (インストール管理専用)
    {
        "williamboman/mason-lspconfig.nvim",
        dependencies = { "williamboman/mason.nvim" },
        opts = {
            ensure_installed = {
                "clangd",
                "lua_ls",
                "marksman",
                "jdtls",
                "lemminx",
                "ts_ls",
            },
        },
    },
}
