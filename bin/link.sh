#!/bin/bash
# dotfiles のリンクを張る（何度実行してもよい）
# 置き換える既存のファイルやディレクトリは ~/.dotfiles_backup/<日時>/ に退避する
set -eu

# リポジトリのルート（このスクリプトの実体は <ルート>/bin/link.sh にある。シンボリックリンク経由で起動しても実体を指す）
DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
BACKUP_DIR="$HOME/.dotfiles_backup/$(date +%Y%m%d_%H%M%S)"
BACKED_UP=0

# 既存のファイル・ディレクトリ・リンクを、元の絶対パスと同じ構造で退避する
backup() {
    local path="$1"
    local dest="$BACKUP_DIR$path"
    mkdir -p "$(dirname "$dest")"
    mv "$path" "$dest"
    BACKED_UP=1
    echo "退避:     $path -> $dest"
}

# link <リポジトリ内のパス> <リンクを置く場所>
link() {
    local src="$DOTFILES/$1" dst="$2"
    if [[ ! -e "$src" ]]; then
        echo "スキップ: $src がない" >&2
        return 0
    fi
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        echo "済み:     $dst"
        return 0
    fi
    # ln -sfn はリンクを置く場所が実在するディレクトリだと、その中にリンクを作ってしまう。
    # そのため既存のものは先に退避する
    if [[ -e "$dst" || -L "$dst" ]]; then
        backup "$dst"
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "リンク:   $dst -> $src"
}

# copy <リポジトリ内のファイル> <コピー先>
# Windows のアプリは WSL のシンボリックリンクを辿れないので、リンクの代わりにコピーする
copy() {
    local src="$DOTFILES/$1" dst="$2"
    if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
        echo "済み:     $dst"
        return 0
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        backup "$dst"
    fi
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    echo "コピー:   $dst <- $src"
}

# === WSL / Linux ==============================================================
link bash/.bashrc ~/.bashrc
link bash/.bash_aliases ~/.bash_aliases
link bash/.dircolors ~/.dircolors
link vim/.vimrc ~/.vimrc
link vim ~/.vim
link vim/.ycm_extra_conf.py ~/.ycm_extra_conf.py
link nvim ~/.config/nvim
link poshthemes ~/.poshthemes
link tmux/.tmux.conf ~/.tmux.conf
# git：名前とメールアドレスは ~/.gitconfig.local（git 管理外）に書き、git/.gitconfig から読み込む
link git/.gitconfig ~/.gitconfig
if [[ ! -f ~/.gitconfig.local ]]; then
    echo "注意:     ~/.gitconfig.local がない。git config --file ~/.gitconfig.local user.name '<名前>' と user.email で書く" >&2
fi
# Claude Code：~/.claude には認証情報や履歴もあるので、設定ファイルだけをリンクする
# リポジトリでは .claude/ に置くと、ここで Claude Code を使ったときにプロジェクトの設定としても読まれるので claude/ に置く
link claude/settings.json ~/.claude/settings.json
link claude/CLAUDE.md ~/.claude/CLAUDE.md
link claude/RTK.md ~/.claude/RTK.md
link claude/keybindings.json ~/.claude/keybindings.json
# 自作のプラグイン（mod とスキル）。claude/settings.json の env の CLAUDE_CODE_PLUGIN_DIRS で中のプラグインを全部読み込む
link claude/mods ~/.claude/mods
# 他人のリポジトリのスキルを1つずつ選んで入れるマーケットプレース。claude/settings.json の extraKnownMarketplaces に書く
link claude/marketplace ~/.claude/marketplace
# rtk：Claude Code のフック（claude/settings.json の rtk hook claude）が使う設定
link rtk ~/.config/rtk
# fcitx5（WSLg の Linux アプリの日本語入力）。fcitx5 は終了時に profile を書き直すので、フォルダごとリンクする
link fcitx5 ~/.config/fcitx5

# === Windows（WSL のときだけ）==================================================
if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then
    # Windows 版 Obsidian の CLI（Obsidian.com）を呼ぶコマンド
    link bin/obsidian ~/.local/bin/obsidian

    # ユーザー名を直接書かず、Windows から取得する
    WIN_HOME="$(cd /mnt/c && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r' || true)"
    if [[ -n "$WIN_HOME" ]]; then
        WIN_HOME="$(wslpath "$WIN_HOME")"
        # WezTerm の設定。以降の変更は bin/watch_wezterm.sh が自動で同期する
        for f in "$DOTFILES"/wezterm/*.lua; do
            name="$(basename "$f")"
            copy "wezterm/$name" "$WIN_HOME/.config/wezterm/$name"
        done
        # GlazeWM の設定。以降の変更は bin/watch_glazewm.sh が自動で同期する
        copy glazewm/config.yaml "$WIN_HOME/.glzr/glazewm/config.yaml"
    else
        echo "スキップ: Windows のユーザーフォルダを取得できなかった" >&2
    fi
fi

# === 環境固有の設定 ===========================================================
# bin/link.local.sh（git 管理外）があれば読み込む。中では link と copy が使える
if [[ -f "$DOTFILES/bin/link.local.sh" ]]; then
    source "$DOTFILES/bin/link.local.sh"
fi

if [[ "$BACKED_UP" == 1 ]]; then
    echo "置き換えたものは $BACKUP_DIR に退避しました"
fi
