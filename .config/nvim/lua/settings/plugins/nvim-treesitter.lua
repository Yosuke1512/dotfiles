return {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    build = ":TSUpdate",
    cmd = { "TSUpdateSync", "TSUpdate", "TSInstall" },
    opts = {
        auto_install = true,
        highlight = { enable = true },
    },
    config = function(_, opts)
        require("nvim-treesitter.config").setup(opts)
        vim.api.nvim_create_autocmd("FileType", {
            callback = function()
                pcall(function()
                    vim.treesitter.get_parser():parse()
                end)
            end,
        })
    end,
}
