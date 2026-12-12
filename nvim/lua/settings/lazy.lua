local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local lazyrepo = "https://github.com/folke/lazy.nvim.git"
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end
vim.opt.rtp:prepend(lazypath)

-- Ubuntu の Neovim は同梱のパーサ（vimdoc、lua など）を /usr/lib/x86_64-linux-gnu/nvim/parser に置くが、
-- lazy.nvim は rtp を作り直すときにそのフォルダを外してしまう。外れると、nvim-treesitter でパーサを入れるまで
-- :helptags などが「No parser for language "vimdoc"」で失敗するので、作り直した後の rtp にも入れる
local bundled_parser_dirs = vim.tbl_filter(function(dir)
    return dir:find("/lib/", 1, true) ~= nil and (vim.uv or vim.loop).fs_stat(dir .. "/parser") ~= nil
end, vim.opt.rtp:get())

require("lazy").setup({
    spec = {
        { import = "settings.plugins" },
    },
    -- install = { colorscheme = { "tokyonight-night" } },
    checker = { enabled = true },
    performance = {
        rtp = {
            paths = bundled_parser_dirs,
        },
    },
})
