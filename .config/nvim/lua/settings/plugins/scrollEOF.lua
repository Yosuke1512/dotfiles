return {
    "Aasim-A/scrollEOF.nvim",
    event = { "CursorMoved", "WinScrolled" },
    opts = {
        pattern = "*",
        insert_mode = "false",
        floating = true,
        disable_filetypes = { "terminal" },
        disable_modes = { "t", "nt" },
    },
}
