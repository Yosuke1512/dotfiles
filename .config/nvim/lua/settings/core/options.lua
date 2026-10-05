---------------------------------------------------------------------
---- 基本設定
---------------------------------------------------------------------
vim.scriptencoding = "utf-8"
vim.opt.encoding = "utf-8"
vim.opt.fileencoding = "utf-8"


vim.opt.number = true           -- 行番号表示
vim.opt.relativenumber = true   -- 現在の行からの相対番号表示

vim.opt.tabstop = 4         -- タブの表示幅
vim.opt.shiftwidth = 4      -- インデントの幅
vim.opt.expandtab = true    -- タブをスペースに展開
vim.opt.autoindent = true   -- 自動インデント

vim.opt.wrap = true                     -- 長い行を画面端で折り返す
vim.opt.breakindent = true              -- 折り返し時, インデントを保持
vim.opt.breakindentopt = { shift = 2 }  -- 折り返し時のインデント幅
-- vim.g.clipboard = {
--     name = "clip",
--     copy = {
--         ["+"] = "clip.exe",
--         ["*"] = "clip.exe",
--     },
--     paste = {
--         ["+"] = "powershell.exe -command Get-Clipboard",
--         ["*"] = "powershell.exe -command Get-Clipboard",
--     },
--     cache_enabled = 0,
-- }
vim.opt.clipboard = "unnamedplus"   -- クリップボードと + レジスタ共有

vim.opt.mouse = "a";        -- Enable mouse mode

vim.opt.updatetime = 250    -- 入力が止まった後に Vim が動き出すまでの時間 [ms]
vim.opt.timeoutlen = 300    -- キー入力の続きを待つ猶予時間 [ms]

vim.opt.confirm = true      -- 終了・バッファ切り替え時に未保存の変更を確認j

---------------------------------------------------------------------
-- ビジュアル設定
---------------------------------------------------------------------
vim.opt.cursorline = true   -- 現在の行にハイライト表示
vim.opt.cursorcolumn = true -- 現在の列にハイライト表示

vim.opt.showmode = false    -- 画面下にモードを表示
vim.opt.showcmd = false     -- 画面下に入力中のコマンドを表示

vim.opt.signcolumn = "yes"  -- 画面左端に sign 列を保持

vim.opt.list = true         -- 不可視文字を表示

vim.opt.splitright = true   -- 新しく垂直分割したとき, 右側に開く
vim.opt.splitbelow = true   -- 新しく水平分割したとき, 下側に開く

-- ヤンク時に一瞬ハイライト
vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking (copying) text",
    group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
    callback = function()
        vim.highlight.on_yank()
    end,
})

vim.opt.scrolloff = 10;     -- 縦スクロール時の余白
vim.opt.sidescrolloff = 10; -- 横スクロール時の余白

---------------------------------------------------------------------
-- 検索設定
---------------------------------------------------------------------
vim.opt.hlsearch = true     -- 検索結果をハイライト表示
vim.opt.incsearch = true    -- 検索語を入力中に一致する単語をハイライト表示

vim.opt.ignorecase = true   -- 検索時, 大小文字を区別しない
vim.opt.smartcase = true    -- 検索時, 大文字が含まれる場合のみ, 大小文字を区別

---------------------------------------------------------------------
-- ファイル処理設定
---------------------------------------------------------------------
vim.opt.backup = false      -- ファイル保存時, バックアップを取らない
vim.opt.writebackup = false -- 書き込み中, 一時的なバックアップを取らない
vim.opt.swapfile = false    -- スワップファイルを使用しない
vim.opt.undofile = false    -- アンドゥ情報をファイルに保存しない
vim.opt.autoread = true     -- ファイルが外部で変更された場合, 自動的に読み込む
