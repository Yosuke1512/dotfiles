return {
    "akinsho/toggleterm.nvim",
    version = "*",
    opts = {
        size = 12,
        hide_numbers = false,
        direction = float,
        on_open = function(term)
            vim.cmd("startinsert")
        end,
        float_opts = {
            border = "curved",
        },
    },
    config = true,
}
