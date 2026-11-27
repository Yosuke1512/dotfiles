local start_dir = vim.fn.getcwd()

return {
    "nvimdev/dashboard-nvim",
    event = "VimEnter",
    dependencies = {
        "nvim-tree/nvim-web-devicons",
    },
    opts = {
        theme = "hyper",
        config = {
            header = {
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣤⣤⣤⣤⣀⠀⠀⠀⠀⠀⠀⠀]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢰⣿⣿⣿⣿⣿⣿⡇⠀⠀⠀⠀⠀⠀]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⠟⢿⡿⠛⠻⣿⣿⠀⠀⠀⠀⠀⠀]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣻⠾⠷⢿⣃⣿⣿⠀⠀⠀⠀⠀⠀]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣼⣷⢬⠶⣜⣽⣿⣿⡄⠀⠀⠀⠀⠀]],
                [[⠀⠀⠀⠐⠲⡲⣶⡄⠀⠀⠀⠀⠲⡒⡶⠒⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣴⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣴⣿⠋⠙⠛⠉⠈⢿⣿⣿⣄⠀⠀⠀⠀]],
                [[⠀⠀⠀⠀⢀⠗⡘⣿⡄⠀⠀⠀⢀⡏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠚⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢠⣾⣿⡟⠀⠀⠀⠀⠀⠈⢿⣿⣿⣧⡀⠀⠀]],
                [[⠀⠀⠀⠀⡸⠀⠣⡹⣷⡀⠀⠀⡸⠁⠀⠀⢀⡠⢤⢄⡀⠀⠀⢀⣀⠤⢄⡀⠀⠀⡄⣠⣀⠄⢀⡄⣠⠀⣀⣀⡄⠀⣀⣀⣤⣀⠤⡤⣀⢀⣀⢤⢤⡀⠀⠀⠀⢀⣾⣿⡿⠁⠀⠀⠀⠀⠀⠀⠸⣿⣿⣿⣧⠀⠀]],
                [[⠀⠀⠀⢠⠃⠀⠀⠱⠹⣿⡀⢀⠃⠀⠀⣴⣏⣀⣀⣣⣯⢀⢴⡞⠁⠀⢸⣻⡆⠀⢸⢹⡇⠀⢀⠟⠁⠈⢃⣿⠁⠀⠁⣽⠏⠀⠀⢇⣿⠁⠀⢠⢡⡇⠀⠀⠀⣼⣿⣿⠃⠀⠀⠀⠀⠀⠀⠀⠀⣻⣿⣿⣿⡄⠀]],
                [[⠀⠀⠀⡌⠀⠀⠀⠀⠱⡹⣷⡜⠀⠀⣰⣿⠀⠀⠀⠀⠀⢢⣿⠀⠀⢀⢆⡿⠀⠀⢸⢸⡇⡰⠁⠀⠀⠠⣾⠃⠀⢀⢲⡟⠀⠀⠀⣼⠇⠀⠀⢂⣿⠁⠀⠀⢀⡿⢿⣿⣄⠀⠀⠀⠀⠀⠀⠀⣼⣿⣿⣿⣿⡁⠀]],
                [[⢀⣠⣘⣇⡀⠀⠀⠀⠀⠱⣹⠁⠀⠀⢍⢻⣶⢦⠶⠋⠀⠎⢿⡀⣠⡼⠛⠀⠀⠀⠀⣸⠏⠀⠀⠀⣠⣳⣏⡀⣀⣎⣾⣁⠀⣠⣻⣏⡀⣀⣰⣾⣇⠀⢠⠖⠋⠀⠀⠻⣿⣿⡄⠀⠀⠀⠀⢰⡿⠈⠛⠉⠀⢻⡄]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⡇⠀⠀⠀⠀⠙⣿⡏⠀⠀⠀⠀⣼⡏⠀⠀⠀⠀⠀⢻]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣄⣀⡀⠀⠀⠀⢹⣿⣶⣶⣶⣿⣿⠃⠀⠀⢀⡴⠞⠋]],
                [[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠉⠉⠛⠒⠖⠚⠉⠀⠀⠀⠀⠘⠷⠶⠞⠋⠀⠀⠀]],
                [[Fast editor. Slow decisions.]],
                [[]],
                [[]],
            },
            disable_move = true,
            packages = {
                enable = true,
            },
            project = {
                enable = true,
                limit = 0,
                action = "Telescope find_files cwd=",
            },
            mru = {
                enable = true,
                limit = 10,
                icon = " ",
                label = "Recent Files",
                cwd_only = false,
            },
            shortcut = {
                {
                    desc = "󰊳 Update",
                    group = "@property",
                    action = "Lazy update",
                    key = "u",
                },
                {
                    icon = " ",
                    icon_hl = "@variable",
                    desc = "Files",
                    group = "Label",
                    action = "Telescope find_files",
                    key = "f",
                },
                {
                    desc = " Buffers",
                    group = "Number",
                    action = "Telescope buffers",
                    key = "b",
                },
                {
                    desc = " Dotfiles",
                    group = "Special",
                    action = "cd ~/dotfiles | edit .",
                    key = ".",
                },
                {
                    desc = "Start dir",
                    group = "Special",
                    action = "cd " .. vim.fn.fnameescape(start_dir) .. " | edit .",
                    key = ","
                },
                {
                    desc = "Quit",
                    group = "DiagnosticError",
                    action = "exit",
                    key = "q",
                },
            },
            footer = {
                "",
                "Have a productive day",
            },
        },
    },

    -- ダッシュボード上ではカーソルを表示しない
    config = function(_, opts)
        require("dashboard").setup(opts)

        local saved_guicursor = nil
        local group = vim.api.nvim_create_augroup("DashboardHideCursor", { clear = true })

        local function hide_cursor()
            if saved_guicursor then return end
            saved_guicursor = vim.o.guicursor
            vim.api.nvim_set_hl(0, "HiddenCursor", { blend = 100, nocombine = true })
            vim.o.guicursor = "a:HiddenCursor"
        end

        local function show_cursor()
            if not saved_guicursor then return end
            vim.o.guicursor = saved_guicursor
            saved_guicursor = nil
        end

        vim.api.nvim_create_autocmd("FileType", {
            group = group,
            pattern = "dashboard",
            callback = function(ev)
                hide_cursor()
                vim.api.nvim_create_autocmd({ "BufLeave", "BufWipeout" }, {
                    group = group,
                    buffer = ev.buf,
                    callback = show_cursor,
                })
                vim.api.nvim_create_autocmd("BufEnter", {
                    group = group,
                    buffer = ev.buf,
                    callback = hide_cursor,
                })
            end,
        })
    end,
}
