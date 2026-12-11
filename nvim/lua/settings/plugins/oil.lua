return {
    "stevearc/oil.nvim",
    ---@module "oil"
    ---@type oil.SetupOpts
    opts = {
        keymaps = {
            ["g."] = "actions.toggle_hidden",
            ["q"] = "actions.close",
            ["<Esc>"] = "actions.close",
        },
    },
    dependencies = { { "nvim-mini/mini.icons", opts = {} } },
    keys = {
        {
            "-",
            function()
                require("oil").open_float()
            end,
            desc = "Open parent directory",
        },
    },
}
