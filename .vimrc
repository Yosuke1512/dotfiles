"シンタックスハイライト
syntax on

"行の自動折り返しoff
set nowrap

"検索結果のハイライト表示
set hlsearch
"ESC2回押しで検索結果のハイライト非表示
nnoremap <ESC><ESC> :nohlsearch<CR>
"検索時の大文字小文字を区別しない
set ignorecase
"大文字を含む検索の場合のみ区別
set smartcase

"バックアップファイルを作らない
set nobackup

"スワップファイルを作らない
set noswapfile

"改行時, 自動インデント
set autoindent
"自動インデントの幅
set shiftwidth=4
"Tab/Backspaceを押したときの「仮想的な幅」
set softtabstop=4
"行頭<Tab>: shiftwidth, 行途中<Tab>: softtabstop
set smarttab
"画面上で表示するTabの幅
set tabstop=4
"Tabを押したらspaceに変換
set expandtab

"エンコーディング
set encoding=utf-8
scriptencoding utf-8

"jキー2度押しでESC\
inoremap <silent> jj <ESC>

"行番号表示
set number

"行末に$を表示しない
set nolist

"カーソルを棒状に
set cursorline

"オートコンプリート使用時のドロップダウン・ウィンドウの削除
set completeopt-=preview

"コマンド入力時<Tab>で補完
set wildmenu

"入力中のコマンドを右下に表示
set showcmd

"ヤンクをOSのクリップボードと共有(+レジスタ)
"設定しないのであれば, ["+y]でヤンク, ["+p]でプット
set clipboard=unnamedplus


"--------------------------------------------------------------------
"plugin(追加後は必ず :PlugInstall を実行すること)
"--------------------------------------------------------------------
call plug#begin('~/.vim/plugged')

Plug 'ycm-core/YouCompleteMe'
Plug 'jiangmiao/auto-pairs'
Plug 'preservim/nerdtree'
Plug 'nathanaelkane/vim-indent-guides'

call plug#end()

filetype plugin indent on

"NERDTree------------------------------------------------------------
"Tab移動
nnoremap <C-l> gt
nnoremap <C-h> gT
"NERDTreeトグル
nnoremap <C-n> :NERDTreeToggle<CR>
"NERDTreeを開いたとき, 常に左端に固定
let g:NERDTreeWinPos = 'left'
"NERDTreeのウィンドウ幅固定
let g:NERDTreeWinSize = 30
"引数なしでvim起動時, 自動でNERDTreeを開く (オプション)
autocmd VimEnter * if argc() == 0 | NERDTree | wincmd p | endif
"新しいタブでNERDTreeをミラーリング
autocmd TabNew * if !exists('t:NERDTreeBufName') && exists('g:NERDTree') | NERDTreeMirror | wincmd p | endif
"タブでNERDTreeのみが残った場合は閉じる
autocmd BufEnter * if winnr('$') == 1 && exists('b:NERDTree') && b:NERDTree.isTabTree() | quit | endif

"Indent Guides-------------------------------------------------------
"デフォルトでの有効化
let g:indent_guides_enable_on_vim_startup = 1
"インデントマークがつく最低の深さ
let g:indent_guides_start_level = 2
"インデントマークのスペース幅
let g:indent_guides_guide_size = 1
"プラグイン提供のカラースキーマ無効化
let g:indent_guides_auto_colors = 0
"奇数番目の色
autocmd VimEnter, Colorscheme * :hi IndentGuidesOdd     guibg=grey ctermbg=240
"偶数番目の色
autocmd VimEnter, Colorscheme * :hi IndentGuidesEven    guibg=grey ctermbg=240


"--------------------------------------------------------------------
"template
"--------------------------------------------------------------------

"c
autocmd BufNewFile *.c :0r ~/.vim/template/c

"h
autocmd BufNewFile *.h
    \ 0r ~/.vim/template/h |
    \ %s/__FILENAME_H__/\=toupper(expand('%:t:r')).'_H_'/ge
set path+=./include/** "ついでにinclude PATH通しておく"

"cpp
autocmd BufNewFile *.cpp :0r ~/.vim/template/cpp

"hpp
autocmd BufNewFile *.hpp
    \ 0r ~/.vim/template/hpp |
    \ %s/__FILENAME_HPP__/\=toupper(expand('%:t:r')).'_HPP_'/ge
set path+=./include/** "ついでにinclude PATH通しておく"

"C/C++共通 (YCMグローバル設定)
let g:ycm_global_ycm_extra_conf = '~/.ycm_extra_conf.py'
let g:ycm_confirm_extra_conf = 0 "YCM設定ファイルの読込み確認をスキップ"

"java
autocmd BufNewFile *.java :0r ~/.vim/template/java





