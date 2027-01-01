local map = vim.keymap.set
local opts = { noremap = true, silent = true }


--------------------------------------------------------------------------------
-- 基本操作
--------------------------------------------------------------------------------

-- ハイライトされた検索語のハイライトを消す
map("n", "<Esc>", "<cmd>nohlsearch<CR>", opts)

-- j ２回押しで terminal mode -> Normal mode
map("i", "jj", "<Esc>", opts)

-- window 移動
map("n", "<C-h>", "<cmd>wincmd h<CR>", opts)
map("n", "<C-j>", "<cmd>wincmd j<CR>", opts)
map("n", "<C-k>", "<cmd>wincmd k<CR>", opts)
map("n", "<C-l>", "<cmd>wincmd l<CR>", opts)

-- 画面分割
map("n", "sj", "<cmd>split<CR>", opts)
map("n", "sl", "<cmd>vsplit<CR>", opts)

-- 行入れ替え
map("n", "<leader>j", "<cmd>move .+1<CR>==", opts)
map("n", "<leader>k", "<cmd>move .-2<CR>==", opts)

-- 行複製
map("n", "<leader><S-j>", "<cmd>t .<CR>", opts)
map("n", "<leader><S-k>", "<cmd>t .-1<CR>", opts)

-- Insert モードのままカーソル移動
map("i", "<C-h>", "<left>", opts)
map("i", "<C-j>", "<down>", opts)
map("i", "<C-k>", "<up>", opts)
map("i", "<C-l>", "<right>", opts)


-- 今のファイルを、種類に結びついたアプリで開く（.html ならブラウザ、.pdf なら PDF ビューア）
-- WSL では Windows のアプリで開くよう wslview（bin/install.sh が入れる）を使う。
-- 指定しないと vim.ui.open は xdg-open を先に選び、PDF などを WSLg の Linux のアプリで開いてしまう
map("n", "<leader>o", function()
    local path = vim.fn.expand("%:p")
    if path == "" then
        vim.notify("ファイルの名前がないので開けない", vim.log.levels.WARN)
        return
    end
    local _, err = vim.ui.open(path, vim.fn.has("wsl") == 1 and { cmd = { "wslview" } } or nil)
    if err then
        vim.notify(err, vim.log.levels.ERROR)
    end
end, opts)

--------------------------------------------------------------------------------
-- neo-tree.nvim
--------------------------------------------------------------------------------

-- neotree 表示/非表示
map("n", "<C-n>", "<cmd>Neotree toggle filesystem reveal left<CR>", opts)


--------------------------------------------------------------------------------
-- dashboard-nvim
--------------------------------------------------------------------------------

-- ダッシュボード画面に戻る
map("n", "<leader>d", "<cmd>Dashboard<CR>", opts)


--------------------------------------------------------------------------------
-- toggleterm.nvim
--------------------------------------------------------------------------------

-- j 2回押し or Esc で Terminal モードを抜ける
map("t", "jj", "<C-\\><C-n>", opts)
map("t", "<Esc>", "<C-\\><C-n>", opts)

-- ターミナル間を移動
map("t", "<C-h>", "<cmd>wincmd h<CR>", opts)
map("t", "<C-j>", "<cmd>wincmd j<CR>", opts)
map("t", "<C-k>", "<cmd>wincmd k<CR>", opts)
map("t", "<C-l>", "<cmd>wincmd l<CR>", opts)

-- ターミナルを開く (float)
map("n", "<leader>tf", "<cmd>ToggleTerm direction=float<CR>", opts)

-- ターミナルを開く (horizontal)
map("n", "<leader>th", function()
    local cnt = vim.v.count > 0 and vim.v.count or 1
    for i=1, cnt do
        vim.cmd(i .. "ToggleTerm direction=horizontal size=12")
    end
end, opts)

-- ターミナルを開く (vertical)
map("n", "<leader>tv", function()
    local cnt = vim.v.count > 0 and vim.v.count or 1
    for i=1, cnt do
        vim.cmd(i .. "ToggleTerm direction=vertical size=80")
    end
end, opts)

-- 番号付きターミナル
map("n", "<leader>tt", function()
    local cnt = vim.v.count
    if cnt == 0 then
        vim.cmd("ToggleTerm")
    else
        vim.cmd(cnt .. "ToggleTerm size=12")
    end
end, opts)

-- 複数ターミナルを開く
map("n", "<leader>to", function()
    local cnt = vim.v.count > 0 and vim.v.count or 1
    for i=1, cnt do
        vim.cmd(i .. "ToggleTerm size=12")
    end
end, opts)

-- 全ターミナルの表示/非表示
map("n", "<leader>ta", "<cmd>ToggleTermToggleAll<CR>", opts)
map("t", "<leader>ta", "<C-\\><C-n><cmd>ToggleTermToggleAll<CR>", opts)

-- <count>td で指定ターミナルを破棄, td で全ターミナルを破棄
map("n", "<leader>td", function()
    local cnt = vim.v.count

    if cnt == 0 then
        -- cnt なし: 全ターミナル破棄
        local terms = require"toggleterm.terminal".get_all()
        local term_cnt = 0
        for _ in pairs(terms) do
            term_cnt = term_cnt + 1
        end

        if term_cnt == 0 then
            print("No terminals to delete")
            return
        end

        local confirm = vim.fn.confirm(
            "Delete all " .. term_cnt .. " terminal(s)?",
            "&Y\n&n",
            2
        )

        if confirm == 1 then
            for _, term in pairs(terms) do
                term:shutdown()
            end
            print("All terminals deleted")
        else
            print("Cancelled")
        end
    else
        -- cnt あり: 指定ターミナル破棄
        local term = require"toggleterm.terminal".get(cnt)
        if not term then
            print("Terminal " .. cnt .. " not found")
            return
        end

        local confirm = vim.fn.confirm(
            "Delete terminal " .. cnt .. "?",
            "&Y\n&n",
            2
        )

        if confirm == 1 then
            term:shutdown()
            print("Terminal " .. cnt .. "deleted")
        else
            print("Cancelled")
        end
    end
end, opts)


--------------------------------------------------------------------------------
-- barbar.nvim
--------------------------------------------------------------------------------

-- Move to previous/next
map("n", "<A-,>", "<cmd>BufferPrevious<CR>", opts)
map("n", "<A-.>", "<cmd>BufferNext<CR>")

-- Re-order to previous/next
map("n", "<A-<>", "<cmd>BufferMovePrevious<CR>", opts)
map("n", "<A->>", "<cmd>BufferMoveNext<CR>", opts)

-- Goto buffer in position...
map("n", "<A-1>", "<cmd>BufferGoto 1<CR>", opts)
map("n", "<A-2>", "<cmd>BufferGoto 2<CR>", opts)
map("n", "<A-3>", "<cmd>BufferGoto 3<CR>", opts)
map("n", "<A-4>", "<cmd>BufferGoto 4<CR>", opts)
map("n", "<A-5>", "<cmd>BufferGoto 5<CR>", opts)
map("n", "<A-6>", "<cmd>BufferGoto 6<CR>", opts)
map("n", "<A-7>", "<cmd>BufferGoto 7<CR>", opts)
map("n", "<A-8>", "<cmd>BufferGoto 8<CR>", opts)
map("n", "<A-9>", "<cmd>BufferGoto 9<CR>", opts)
map("n", "<A-0>", "<cmd>BufferLast<CR>", opts)

-- Pin/unpin buffer
map("n", "<A-p>", "<cmd>BufferPin<CR>", opts)

-- Close buffer
map("n", "<A-c>", "<cmd>BufferClose<CR>", opts)

-- Restore buffer
map("n", "<A-s-c>", "<cmd>BufferRestore<CR>", opts)


--------------------------------------------------------------------------------
-- telescope.nvim
--------------------------------------------------------------------------------

map("n", "<leader>ff", "<cmd>Telescope find_files<CR>", opts)
map("n", "<leader>fg", "<cmd>Telescope live_grep<CR>", opts)
map("n", "<leader>fb", "<cmd>Telescope buffers<CR>", opts)
map("n", "<leader>fh", "<cmd>Telescope help_tags<CR>", opts)


--------------------------------------------------------------------------------
-- accelerated-jk.nvim
--------------------------------------------------------------------------------

map("n", "j", "<Plug>(accelerated_jk_j)", opts)
map("n", "k", "<Plug>(accelerated_jk_k)", opts)


--------------------------------------------------------------------------------
-- glance.nvim
--------------------------------------------------------------------------------

map("n", "gD", "<cmd>Glance definitions<CR>")
map("n", "gR", "<cmd>Glance references<CR>")
map("n", "gY", "<cmd>Glance type_definitions<CR>")
map("n", "gM", "<cmd>Glance implementations<CR>")


--------------------------------------------------------------------------------
-- vim-translator
--------------------------------------------------------------------------------

-- 英和翻訳
map("n", "<leader>tej", "<cmd>TranslateW<CR>", vim.tbl_extend("force", opts, { desc = "英->和翻訳" }))
map("v", "<leader>tej", ":TranslateW<CR>", vim.tbl_extend("force", opts, { desc = "英->和翻訳" }))

-- 和英翻訳
map("n", "<leader>tje", "<cmd>TranslateW!<CR>", vim.tbl_extend("force", opts, { desc = "和->英翻訳" }))
map("v", "<leader>tje", ":TranslateW!<CR>", vim.tbl_extend("force", opts, { desc = "和->英翻訳" }))


--------------------------------------------------------------------------------
-- markdown-preview.nvim
--------------------------------------------------------------------------------

-- markdow preview toggle
map("n", "<C-p>", "<cmd>MarkdownPreviewToggle<CR>")


--------------------------------------------------------------------------------
-- showkeys
--------------------------------------------------------------------------------

map("n", "<leader>tk", "<cmd>ShowkeysToggle<CR>", vim.tbl_extend("force", opts, { desc = "ShowkeysToggle" }))










