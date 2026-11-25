return {
    "lervag/vimtex",
    lazy = false, -- vimtex は遅延ロードしない (公式推奨)
    init = function()
        vim.g.vimtex_view_method = "general"
        vim.g.vimtex_view_general_viewer = "wslview"
        vim.g.vimtex_compiler_method = "latexmk"
        -- 日本語は LuaLaTeX でコンパイル
        vim.g.vimtex_compiler_latexmk_engines = { _ = "-lualatex" }
        vim.g.vimtex_compiler_latexmk = {
            options = {
                "-synctex=1",
                "-interaction=nonstopmode",
                "-file-line-error",
            },
        }
        -- 警告が多すぎる場合は抑制できる
        vim.g.vimtex_quickfix_mode = 0
    end,
}
