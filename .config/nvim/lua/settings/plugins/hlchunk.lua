return {
    "shellRaining/hlchunk.nvim",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    config = function()
        require("hlchunk").setup({
            chunk = {
                enable = true,
                style = {
                    {fg = "#00ffff"},
                    {fg = "#ff0000"},
                },
                chars = {
                    horizontal_line = "─",
                    vertical_line = "│",
                    left_top = "╭",
                    left_bottom = "╰",
                    right_arrow = ">",
                },
                delay = 100,
                duration = 500,
            },
            indent = {
                enable = true,
            },
        })
    end,
}
