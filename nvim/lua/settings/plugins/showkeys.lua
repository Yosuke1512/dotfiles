return {
    "nvzone/showkeys",
    event = "VeryLazy",
    opts = {
        maxkeys = 5,
    },
    config = function(_, opts)
        require("showkeys").setup(opts)
        vim.cmd("ShowkeysToggle")
    end,
}
