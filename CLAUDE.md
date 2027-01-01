# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 概要

WSL（Ubuntu）と、そこから使う Windows のアプリ（WezTerm、GlazeWM、AutoHotKey）の dotfiles。ビルドやテスト、lint の仕組みはない。

## コマンド

```bash
bin/install.sh                # 新しいマシンで1回実行する。ツールを入れ、bin/link.sh を実行し、Vim と Neovim のプラグインまで入れる
bin/install.sh --with-tex     # TeX Live も入れる（--with-docker で Docker も。--no-link でリンクとプラグインを飛ばす）
bin/link.sh                   # リンクとコピーをやり直す。何度実行してもよい
nvim --headless '+Lazy! restore' +qa   # Neovim のプラグインを nvim/lazy-lock.json のとおりに入れる
```

- `install.sh` と `link.sh` はどちらも何度実行してもよい。入っているものやリンク済みのものは飛ばし、更新はしない
- 監視スクリプト（`bin/watch_*.sh`）は WSL のとき `.bashrc` が起動する。スクリプトを書き換えたら `pkill -f watch_wezterm.sh` などで止めてから新しいシェルを開く
- Python の仮想環境 `~/.local/bin/myenv`（pyenv の Python 3.12.0）の中身は `requirements.txt` で管理する。合わせ直すときは仮想環境を消してから `install.sh` を実行する

## 構成

### 1アプリ1フォルダ、置き場所は `bin/link.sh` に書く

- アプリごとのフォルダをリポジトリのルートに置く。フォルダ名にドットを付けない
- 特に `.claude/` は使わない。ここで Claude Code を使うとプロジェクトの設定として読まれてしまうので、Claude Code のユーザー設定は `claude/` に置く。`claude/CLAUDE.md` はユーザー全体の指示（`~/.claude/CLAUDE.md` のリンク元）で、このリポジトリ用の指示ではない
- スクリプト（`*.sh`）はアプリのフォルダに入れず、すべて `bin/` に置く
- PATH から呼ぶ自作のコマンドも拡張子なしで `bin/` に置き、`link.sh` で `~/.local/bin/` にリンクする（例: `bin/obsidian` は Windows 版 Obsidian の CLI `Obsidian.com` を呼ぶ。WSL のときだけリンクする）
- ホームのどこに置くかは `bin/link.sh` に1行ずつ書く。新しい設定を追加したら、フォルダを作って `link.sh` に1行足す
- マシン固有のリンクは `bin/link.local.sh`（git 管理外）に書く。`link.sh` が読み込み、中で `link` と `copy` が使える

### リンクとコピーの使い分け

- WSL 側の設定（`bash/`、`vim/`、`nvim/`、`poshthemes/`、`tmux/`、`git/`、`claude/`、`rtk/`、`fcitx5/`）はシンボリックリンクで置く。置き換えた既存のファイルは `~/.dotfiles_backup/<日時>/` に退避する
- Windows のアプリは WSL のシンボリックリンクを辿れないので、`wezterm/`、`glazewm/`、`ahk/` はコピーする。`link.sh` が最初にコピーし、以降は `.bashrc` から起動した `bin/watch_*.sh` が `inotifywait` で変更を見て Windows 側へコピーする
  - 設定はリポジトリ側で編集する。Windows 側で直接編集しても次の同期で上書きされる
  - WezTerm と GlazeWM の監視は削除を Windows 側に反映しない（エディタが保存時にファイルを一度移すため）。AutoHotKey の監視は削除も反映する
  - GlazeWM は自動では読み直さないので、反映するには alt+shift+r を押す
- Windows のユーザーフォルダは `cmd.exe /c 'echo %USERPROFILE%'` と `wslpath` で求める。ユーザー名をパスに直接書かない
- Windows 側のツール自体は `install.sh` では入れない

### リポジトリのルートの求め方

スクリプトと `.bashrc` は、自分の実体の場所（`readlink -f "${BASH_SOURCE[0]}"`）からリポジトリのルートを求める。シンボリックリンク経由で起動されても正しいパスになる。`.bashrc` では `cd` が zoxide に置き換わっているので `builtin cd` を使う。

### ホームのファイルはリポジトリへのリンク

`~/.bashrc` などはリポジトリへのリンクなので、インストーラーが `~/.bashrc` に書き足すとリポジトリが書き換わる。そのため `install.sh` では次のようにしている。ツールを追加するときも同じ方針にする。

- fzf は `--no-update-rc`、rustup は `--no-modify-path` で入れ、読み込みは `.bashrc` に自分で書く
- nvm はインストールスクリプトを使わず、git clone で入れる
- `rtk init -g` は実行しない（それが書き換える `~/.claude/` の `settings.json`、`CLAUDE.md`、`RTK.md` は `claude/` で管理している）
- 実行の前後で `git status` を比べ、リポジトリが変わっていたら知らせる

git の設定も同じで、`git config --global` や `gh auth setup-git` はリンクを辿って `git/.gitconfig` を書き換える。リポジトリは公開しているので、名前とメールアドレス、マシン固有の値（`credential.helper` など）は `git config --file ~/.gitconfig.local` で `~/.gitconfig.local`（git 管理外）に書く。`git/.gitconfig` が最後に読み込むので、同じ項目はこちらが優先される。

### Claude Code と rtk

- `claude/settings.json` の PreToolUse フックで、Bash コマンドを `rtk hook claude` に通す。rtk の設定は `rtk/`（`~/.config/rtk` にフォルダごとリンク）
- `rtk/pipeline.toml` には API キーの環境変数名だけを書き、キーそのものは書かない
- `claude/mods/` は自作のプラグイン（mod とスキル）。フォルダごと `~/.claude/mods` にリンクし、`claude/settings.json` の `env` の `CLAUDE_CODE_PLUGIN_DIRS` に `~/.claude/mods` を書いて、中のプラグインを全部読み込む。プラグインを足すときはフォルダを作るだけでよく、次のセッションから読み込まれる。読み込んだ mod はファイルを保存すると読み直される
  - `tex-raster` は返答中の数式を TeX で PNG にし、tmux の別ペインに表示する。ペインはセッションで最初に数式が出たときに自動で開き、`/texview` でも開ける。ペインと表示内容は tmux のウィンドウごとに分かれる。TeX Live（`install.sh --with-tex`）と、仮想環境の numpy と Pillow を使う
  - `my-skills` は自作のスキルをまとめるプラグイン。`skills/<名前>/SKILL.md` に1スキル1フォルダで置き、`/my-skills:<名前>` で呼ぶ
- スキルはすべてプラグインで入れ、`~/.claude/skills/` には置かない。そこにあるのは Claude Code が自動で作る `synced/`（claude.ai から同期されるスキル）と `.trash/` だけにする
  - 他人のプラグインは `claude plugin install <名前>@<マーケットプレース> --scope user` で入れる。`claude/settings.json` の `enabledPlugins` に書き足される（リンクは外れない）
  - 公式（`claude-plugins-official`）以外のマーケットプレースは `extraKnownMarketplaces` にも書く
  - 他人のリポジトリのスキルを一部だけ入れるとき（プラグインになっていない、またはプラグインだと要らないスキルまで入るとき）は、`claude/marketplace/.claude-plugin/marketplace.json`（マーケットプレース `dotfiles`）に1スキル1プラグインで書く。source は `git-subdir` でスキルのフォルダを指す（`SKILL.md` がルートにあるプラグインは1つのスキルとして読まれる）。書いたら `claude plugin marketplace update dotfiles` の後に `claude plugin install <名前>@dotfiles --scope user` で入れる
  - `claude/marketplace/` はフォルダごと `~/.claude/marketplace` にリンクする。`extraKnownMarketplaces` の `path` は CLI が `~` を絶対パスに直して書くので、絶対パスのままにしている

### 日本語入力（`fcitx5/`）

- WSLg の Linux アプリには Windows の IME が効かないので、Linux 側の fcitx5 と mozc を使う。`install.sh` が WSL のときに入れる
- `.bashrc` が WSL で `DISPLAY` があるときに、環境変数（`GTK_IM_MODULE` など）を設定し、fcitx5 を `--disable=wayland` で起動する。WSLg の Weston は IME 用のプロトコルに対応していないため X11 で動かす
- `fcitx5/` はフォルダごと `~/.config/fcitx5` にリンクする。fcitx5 は終了時に `profile` を書き直し、`fcitx5-configtool` で設定を変えると `config` をすべての項目を書いた形で上書きする

### WSLg のウィンドウの位置合わせ（`bin/watch_wslg.sh`）

- WSLg のウィンドウ（Windows 側は `msrdc.exe` の `RAIL_WINDOW`）を GlazeWM などが動かしても、Linux 側の Weston には伝わらず、マウスの位置がずれる。X11 の窓を動かすと Weston が Windows 側の窓も動かすので、`watch_wslg.sh` が Linux 側の窓を Windows 側の位置に合わせる。GlazeWM では WSLg のウィンドウを floating で管理する
- `watch_wslg.py` が `watch_wslg.ps1` を `powershell.exe -EncodedCommand` で起動する（Windows PowerShell 5.1 は BOM のない .ps1 を Shift_JIS として読むため）。PowerShell 側は窓の位置を 0.1 秒ごとに調べて、止まった窓を出力する。Python 側は libX11 を ctypes で呼んで X11 の窓を動かす。新しく入れるものはない
- 窓の対応はタイトルで取る（Windows 側のタイトルは末尾に ` (<ディストリビューション名>)` が付く）。合わせられるのは X11 の窓だけなので、`.bashrc` で `GDK_BACKEND=x11` と `QT_QPA_PLATFORM=xcb` を設定し、`WAYLAND_DISPLAY` を消している。GlazeWM のルールも、Wayland の窓がずれないよう `set-floating --centered=false` にして、開いたときに動かさない
- X11 の座標は Windows の仮想画面の左上が原点。Windows 側の窓には Weston が描く影（上下左右 32px）が含まれる。ディスプレイのスケールは 100% を前提にしている
- 大きさを変えてから位置を変える。一度に変えると、モニターをまたぐときに Weston が新しい大きさを Windows 側に伝えないことがある

### Neovim（`nvim/`）

- `init.lua` → `lua/settings/core/`（オプションとキーマップ）と `lua/settings/lazy.lua`（lazy.nvim）
- プラグインは `lua/settings/plugins/` に1プラグイン1ファイルで置く。`{ import = "settings.plugins" }` で全部読み込まれるので、ファイルを足すだけでよい
- LSP を追加するときは、`lua/settings/plugins/lsp.lua` の `servers` と `ensure_installed` の2か所に名前を足し、`lua/settings/plugins/lsp/<名前>.lua` に `vim.lsp.config(...)` で設定を書く。LSP 本体は mason が Neovim を初めて開いたときに入れる
- Neovim は PPA（unstable）の新しいものを前提にしている（`vim.lsp.config` などを使う）
- クリップボードは、WSL では `win32yank.exe`（`install.sh` が `/usr/local/bin` に入れる）を `lua/settings/core/options.lua` で指定して使う。WSL でないときは Neovim が選ぶ `xclip`（X11）か `wl-clipboard`（Wayland）を使う
- `lazy-lock.json` は管理している。`lazy.lua` には、Ubuntu の Neovim が同梱するパーサのフォルダを lazy.nvim が rtp から外してしまうのを直す処理がある

### Vim（`vim/`）

- プラグインは vim-plug。`.gitignore` で `vim/` の中は `.vimrc`、`.ycm_extra_conf.py`、`autoload/`（vim-plug 本体）、`template/` だけを管理する
- YouCompleteMe は Vim が読み込める Ubuntu の `/usr/bin/python3` でビルドする（pyenv や仮想環境の Python は使わない）

## 書き方

- コメント、スクリプトの出力、コミットメッセージは日本語で書く
- コミットメッセージは `feat:`、`fix(nvim):`、`refactor:`、`chore:`、`docs:` のような接頭辞の後に、変更の要約を日本語で書く。本文には何をなぜ変えたかを書く
- `list.md` と `task.md` は git 管理外の作業メモ。`list.md` には管理する予定の設定や残っている作業がまとまっている
