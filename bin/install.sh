#!/bin/bash
# WSL（Ubuntu）の環境を作る（何度実行してもよい）
# ツールを入れてから bin/link.sh で dotfiles のリンクを張り、最後に Vim と Neovim のプラグインを入れる
# すでに入っているものは飛ばす。更新はしないので、更新はそれぞれのツールのやり方で行う
# Windows 側のツール（WezTerm、GlazeWM、AutoHotKey など）は入れない
set -euo pipefail

usage() {
    cat <<'EOF'
使い方: bin/install.sh [オプション]

  --with-tex     TeX Live（LuaLaTeX と日本語。数 GB ある）も入れる
  --with-docker  Docker Engine も入れる
  --no-link      bin/link.sh を実行しない（Vim と Neovim のプラグインも入れない）
  -h, --help     この説明を表示する
EOF
}

# リポジトリのルート（このスクリプトの実体は <ルート>/bin/install.sh にある）
DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

# pyenv で入れて既定にする Python（requirements.txt はこのバージョンの仮想環境で作った）
PYTHON_VERSION=3.12.0
# .bashrc が起動時に有効にする仮想環境
VENV="$HOME/.local/bin/myenv"
# nvm で入れて既定にする Node.js
NODE_VERSION=22
# YouCompleteMe で使う補完（C# は mono が要るので入れない）
YCM_COMPLETERS=(--clangd-completer --go-completer --rust-completer --ts-completer --java-completer)

WITH_TEX=0
WITH_DOCKER=0
DO_LINK=1
while (($#)); do
    case "$1" in
        --with-tex) WITH_TEX=1 ;;
        --with-docker) WITH_DOCKER=1 ;;
        --no-link) DO_LINK=0 ;;
        -h | --help) usage; exit 0 ;;
        *) echo "エラー: 知らないオプション: $1" >&2; usage >&2; exit 1 ;;
    esac
    shift
done

# === 共通 =====================================================================
CURRENT="準備"

section() {
    CURRENT="$1"
    printf '\n\033[1;34m==> %s\033[0m\n' "$1"
}

skip() {
    echo "済み:     $1"
}

has() {
    command -v "$1" >/dev/null 2>&1
}

# 途中で止まったら、どこで止まったかを出す（入っているものは飛ばすので、直してからもう一度実行すればよい）
trap 'rc=$?; if ((rc != 0)); then echo "エラー: 「$CURRENT」の途中で止まりました（終了コード $rc）。直してからもう一度実行してください" >&2; fi' EXIT

# このスクリプトの中で入れるツールを、後の手順で使えるようにする
export PYENV_ROOT="$HOME/.pyenv"
export NVM_DIR="$HOME/.nvm"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PYENV_ROOT/bin:$HOME/go/bin:$PATH"
mkdir -p "$HOME/.local/bin"

if [[ $EUID -eq 0 ]]; then
    echo "エラー: root ではなく普段のユーザーで実行してください（必要なところでは sudo を使う）" >&2
    exit 1
fi
OS_ID="$(. /etc/os-release && echo "${ID:-}")"
CODENAME="$(. /etc/os-release && echo "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}")"
if [[ "$OS_ID" != ubuntu ]]; then
    echo "エラー: Ubuntu 用のスクリプトです" >&2
    exit 1
fi
ARCH="$(dpkg --print-architecture)"

# インストーラーが ~/.bashrc などに書き足すと、リンク先のリポジトリが書き換わる。最後に比べて知らせる
REPO_STATUS_BEFORE="$(git -C "$DOTFILES" status --porcelain)"

# sudo を使う手順は最初にまとめる（時間のかかるビルドの後でパスワードを聞かれないように）
echo "apt などで sudo を使うので、パスワードを聞かれることがあります"
sudo -v

# === apt ======================================================================
install_apt() {
    section "apt のパッケージ"
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y software-properties-common ca-certificates curl gnupg

    # Neovim：Ubuntu のものは古いので PPA（unstable）から入れる。設定は vim.lsp.config など新しい機能を使う
    if compgen -G '/etc/apt/sources.list.d/neovim-ppa-ubuntu-unstable-*' >/dev/null; then
        skip "PPA neovim-ppa/unstable"
    else
        sudo add-apt-repository -y ppa:neovim-ppa/unstable
    fi

    local pkgs=(
        # 基本
        build-essential git curl wget unzip zip pkg-config
        # シェル（bin/watch_*.sh が inotify-tools を、.bash_aliases が chafa を使う）
        bash-completion inotify-tools ripgrep fd-find bat chafa btop htop tree tmux
        # エディタ（vim-gtk3 はクリップボードと Python 3 に対応した Vim。YouCompleteMe のビルドに cmake と python3-dev を使う）
        vim-gtk3 neovim cmake python3-dev python3-venv luarocks
        # pyenv で Python をビルドするのに使う
        libssl-dev zlib1g-dev libbz2-dev libreadline-dev libsqlite3-dev libncurses-dev
        xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev
        # Java（.bashrc の JAVA_HOME と Neovim の jdtls が使う）と Go（lazygit を go install で入れる）
        openjdk-21-jdk maven golang
    )
    # WSL：vimtex が PDF を Windows のビューアで開くのに wslview を使う
    # WSLg の Linux アプリには Windows の IME が効かないので、日本語入力に fcitx5 と mozc を使う（.bashrc が起動する）
    if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then
        pkgs+=(wslu fcitx5 fcitx5-mozc fcitx5-frontend-all fcitx5-config-qt)
    else
        # WSL でないとき：Neovim がクリップボードを使うのに、X11 では xclip、Wayland では wl-clipboard を使う
        # （WSL では win32yank.exe を使う。install_win32yank で入れる）
        pkgs+=(xclip wl-clipboard)
    fi
    # TeX Live：vimtex は latexmk と LuaLaTeX でコンパイルする
    if ((WITH_TEX)); then
        pkgs+=(
            latexmk biber texlive-luatex texlive-xetex texlive-lang-japanese texlive-latex-extra
            texlive-fonts-recommended texlive-fonts-extra texlive-science texlive-bibtex-extra texlive-plain-generic
        )
    fi
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
}

# Docker の公式の手順（https://docs.docker.com/engine/install/ubuntu/）
install_docker() {
    section "Docker Engine"
    if has docker; then
        skip "docker（$(command -v docker)）"
        return
    fi
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc
    sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $CODENAME
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    # sudo なしで docker を使えるようにする（入り直してから効く）
    sudo usermod -aG docker "$(id -un)"
    if [[ ! -d /run/systemd/system ]]; then
        echo "注意: systemd が動いていないので、Docker のデーモンが自動で起動しません（WSL なら /etc/wsl.conf に [boot] systemd=true を書く）" >&2
    fi
}

# .bashrc は ~/.local/bin を PATH に足す前に oh-my-posh を呼ぶので、/usr/local/bin に置く
install_oh_my_posh() {
    section "oh-my-posh"
    if has oh-my-posh; then
        skip "oh-my-posh（$(command -v oh-my-posh)）"
        return
    fi
    local tmp
    tmp="$(mktemp)"
    curl -fsSL -o "$tmp" "https://github.com/JanDeDobbeleer/oh-my-posh/releases/latest/download/posh-linux-$ARCH"
    sudo install -m 0755 "$tmp" /usr/local/bin/oh-my-posh
    rm -f "$tmp"
    echo "入れた:   /usr/local/bin/oh-my-posh"
}

# WSL の Neovim がクリップボードに使う（nvim/lua/settings/core/options.lua で指定している）
# .bashrc を読まずに起動したときも見つかるように、~/.local/bin ではなく /usr/local/bin に置く
install_win32yank() {
    section "win32yank"
    if has win32yank.exe; then
        skip "win32yank.exe（$(command -v win32yank.exe)）"
        return
    fi
    local tmp
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/win32yank.zip" "https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip"
    unzip -q "$tmp/win32yank.zip" win32yank.exe -d "$tmp"
    sudo install -m 0755 "$tmp/win32yank.exe" /usr/local/bin/win32yank.exe
    rm -rf "$tmp"
    echo "入れた:   /usr/local/bin/win32yank.exe"
}

# Google ドライブ（G:）は仮想ドライブで、WSL が自動でマウントしないことがあるので /etc/fstab に書く
# nofail を付けて、G: がないとき（Google ドライブが未起動など）も WSL の起動を妨げないようにする
setup_gdrive_mount() {
    section "Google ドライブ（/mnt/g）のマウント"
    if awk '$1 !~ /^#/ && $2 == "/mnt/g" { found = 1 } END { exit !found }' /etc/fstab; then
        skip "/etc/fstab の /mnt/g"
    else
        # 末尾に改行がないと最後の行につながるので、足してから書く
        if [[ -s /etc/fstab && -n "$(tail -c 1 /etc/fstab)" ]]; then
            echo | sudo tee -a /etc/fstab >/dev/null
        fi
        echo "G: /mnt/g drvfs defaults,uid=$(id -u),gid=$(id -g),nofail 0 0" | sudo tee -a /etc/fstab >/dev/null
        echo "書いた:   /etc/fstab に /mnt/g"
    fi
    if mountpoint -q /mnt/g; then
        skip "/mnt/g のマウント"
        return
    fi
    sudo mkdir -p /mnt/g
    if sudo mount /mnt/g && mountpoint -q /mnt/g; then
        echo "マウント: /mnt/g"
    else
        echo "注意: /mnt/g をマウントできませんでした。Windows で Google ドライブを起動してから sudo mount /mnt/g を実行してください" >&2
    fi
}

# === シェルのツール ===========================================================
install_shell_tools() {
    section "シェルのツール（bat、zoxide、fzf）"

    # Ubuntu では bat が batcat という名前で入るので、bat でも呼べるようにする
    if has bat; then
        skip "bat"
    else
        ln -s /usr/bin/batcat "$HOME/.local/bin/bat"
        echo "リンク:   $HOME/.local/bin/bat -> /usr/bin/batcat"
    fi

    # zoxide：公式のスクリプトで ~/.local/bin に入れる
    if has zoxide; then
        skip "zoxide"
    else
        curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
    fi

    # fzf：.bashrc が ~/.fzf.bash を読み込む。~/.bashrc はリポジトリへのリンクなので書き足させない（--no-update-rc）
    if [[ ! -d "$HOME/.fzf" ]]; then
        git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    fi
    if [[ -x "$HOME/.fzf/bin/fzf" && -f "$HOME/.fzf.bash" ]]; then
        skip "fzf"
    else
        "$HOME/.fzf/install" --key-bindings --completion --no-update-rc --no-zsh --no-fish
    fi
}

# === Python ===================================================================
install_python() {
    section "pyenv と Python $PYTHON_VERSION"
    if [[ -d "$PYENV_ROOT" ]]; then
        skip "pyenv"
    else
        git clone https://github.com/pyenv/pyenv.git "$PYENV_ROOT"
    fi
    if [[ -d "$PYENV_ROOT/versions/$PYTHON_VERSION" ]]; then
        skip "Python $PYTHON_VERSION"
    else
        pyenv install "$PYTHON_VERSION"
    fi
    # 既定のバージョンがまだ決まっていないときだけ決める（あとで自分で変えたものは上書きしない）
    if [[ ! -f "$PYENV_ROOT/version" ]]; then
        pyenv global "$PYTHON_VERSION"
    fi

    section "Python の仮想環境（$VENV）"
    if [[ -x "$VENV/bin/python" ]]; then
        skip "$VENV（中身を requirements.txt に合わせ直すときは、消してからもう一度実行する）"
        return
    fi
    "$PYENV_ROOT/versions/$PYTHON_VERSION/bin/python" -m venv "$VENV"
    "$VENV/bin/python" -m pip install --upgrade pip
    # 途中で失敗したら作りかけの仮想環境を消す（次に実行したときに作り直す）
    if ! "$VENV/bin/python" -m pip install -r "$DOTFILES/requirements.txt"; then
        rm -rf "$VENV"
        return 1
    fi
}

# === Node.js ==================================================================
install_node() {
    section "nvm と Node.js $NODE_VERSION"
    # 公式の手動インストールの手順で入れる（インストールスクリプトは ~/.bashrc に書き足すので使わない）
    if [[ -s "$NVM_DIR/nvm.sh" ]]; then
        skip "nvm"
    else
        git clone https://github.com/nvm-sh/nvm.git "$NVM_DIR"
        git -C "$NVM_DIR" checkout \
            "$(git -C "$NVM_DIR" describe --abbrev=0 --tags --match 'v[0-9]*' "$(git -C "$NVM_DIR" rev-list --tags --max-count=1)")"
    fi

    # nvm は set -eu と pipefail を前提にしていないので、使う間だけ外す
    local rc=0
    set +eu +o pipefail
    . "$NVM_DIR/nvm.sh" --no-use
    if nvm which "$NODE_VERSION" >/dev/null 2>&1; then
        skip "Node.js $NODE_VERSION（$(nvm version "$NODE_VERSION")）"
    else
        nvm install "$NODE_VERSION" || rc=1
    fi
    if ((rc == 0)) && [[ ! -e "$NVM_DIR/alias/default" ]]; then
        nvm alias default "$NODE_VERSION" || rc=1
    fi
    # YouCompleteMe のビルド（--ts-completer）で npm を使うので、この後も使えるようにしておく
    if ((rc == 0)); then
        nvm use default >/dev/null || rc=1
    fi
    set -euo pipefail
    return "$rc"
}

# === Rust と Go ===============================================================
install_rust_go() {
    section "Rust と tree-sitter"
    # ~/.bashrc と ~/.profile に書き足させない（.bashrc で ~/.cargo/env を読み込む）
    if has rustup; then
        skip "rustup"
    else
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
    fi
    # nvim-treesitter（main ブランチ）がパーサをビルドするのに使う
    if has tree-sitter; then
        skip "tree-sitter"
    else
        cargo install --locked tree-sitter-cli
    fi

    section "lazygit"
    if has lazygit; then
        skip "lazygit"
    else
        go install github.com/jesseduffield/lazygit@latest
    fi
}

# === Claude Code と rtk =======================================================
install_claude() {
    section "Claude Code と rtk"
    # 公式のネイティブインストーラーで ~/.local/bin に入れる（自動で更新される）
    if has claude; then
        skip "Claude Code（$(command -v claude)）"
    else
        curl -fsSL https://claude.ai/install.sh | bash
    fi
    # rtk：claude/settings.json のフックが使う。公式のスクリプトで ~/.local/bin に入れる
    # rtk init -g は実行しない（それが書き換える ~/.claude の settings.json、CLAUDE.md、RTK.md は claude/ で管理している）
    if has rtk; then
        skip "rtk"
    else
        curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
    fi
}

# === エディタのプラグイン（リンクを張った後） =================================
install_vim_plugins() {
    section "Vim のプラグイン"
    # vim-plug（vim/autoload/plug.vim）で .vimrc に書いたプラグインを入れる。入っているものは飛ばす
    # -N がないと vi 互換モードになり、.vimrc の行継続（\）がエラーになる
    vim -N -es -u "$HOME/.vimrc" -i NONE -c 'PlugInstall' -c 'qa'

    local ycm="$HOME/.vim/plugged/YouCompleteMe"
    if compgen -G "$ycm/third_party/ycmd/ycm_core*.so" >/dev/null; then
        skip "YouCompleteMe のビルド"
    else
        # Vim が使う Python（Ubuntu の python3）でビルドする。pyenv や仮想環境の Python では Vim から読み込めない
        (cd "$ycm" && /usr/bin/python3 install.py "${YCM_COMPLETERS[@]}")
    fi
}

install_nvim_plugins() {
    section "Neovim のプラグイン"
    # lazy.nvim 本体：nvim/lua/settings/lazy.lua は stable の最新を入れるが、Lazy restore は本体を lock の版に戻さず、
    # lazy-lock.json が書き換わってしまう。そのため Neovim を起動する前に lock の版で入れておく
    local lazypath="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy/lazy.nvim"
    if [[ ! -d "$lazypath" ]]; then
        local commit
        commit="$(sed -n 's/^ *"lazy\.nvim": {.*"commit": "\([0-9a-f]*\)".*/\1/p' "$DOTFILES/nvim/lazy-lock.json")"
        git clone --filter=blob:none https://github.com/folke/lazy.nvim.git "$lazypath"
        if [[ -n "$commit" ]]; then
            git -C "$lazypath" checkout -q "$commit"
        fi
    fi
    # ほかのプラグインを lazy-lock.json のとおりに入れる
    # LSP（mason-lspconfig の ensure_installed）は、Neovim を初めて開いたときに自動で入る
    nvim --headless '+Lazy! restore' +qa
}

# === 実行 =====================================================================
install_apt
if ((WITH_DOCKER)); then
    install_docker
fi
install_oh_my_posh
if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then
    install_win32yank
    setup_gdrive_mount
fi
install_shell_tools
install_python
install_node
install_rust_go
install_claude

if ((DO_LINK)); then
    section "dotfiles のリンク"
    "$DOTFILES/bin/link.sh"
    install_vim_plugins
    install_nvim_plugins
fi

CURRENT="後片付け"
if [[ "$(git -C "$DOTFILES" status --porcelain)" != "$REPO_STATUS_BEFORE" ]]; then
    echo >&2
    echo "注意: 実行中にリポジトリの中身が変わりました。インストーラーが設定を書き換えていないか確認してください" >&2
    git -C "$DOTFILES" status --short >&2
fi

printf '\n\033[1;32m==> 終わりました\033[0m\n'
echo "- 新しいシェルを開くと、設定とツールが読み込まれます"
echo "- Neovim を初めて開いたときに、LSP が mason で自動で入ります"
if ((DO_LINK == 0)); then
    echo "- リンクはまだ張っていません。bin/link.sh を実行してください"
fi
if ((WITH_DOCKER)); then
    echo "- docker を sudo なしで使うには、入り直してください（WSL なら wsl.exe --shutdown）"
fi
