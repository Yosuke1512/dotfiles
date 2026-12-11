return {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    build = ":TSUpdate",
    cmd = { "TSUpdateSync", "TSUpdate", "TSInstall" },
    config = function()
        require("nvim-treesitter").setup()
        -- main ブランチには highlight の設定がないので、ハイライトは自分で開始する
        vim.api.nvim_create_autocmd("FileType", {
            callback = function(args)
                -- tex は vimtex の syntax を使う（treesitter のハイライトと併用できない）
                if args.match == "tex" then
                    return
                end
                pcall(vim.treesitter.start, args.buf)
            end,
        })
    end,
}
