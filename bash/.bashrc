# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

eval $(dircolors -b ~/.dircolors)


# ==============================================================================
# === oh-my-posh ===============================================================
# ==============================================================================
eval "$(oh-my-posh init bash --config ~/.poshthemes/craver.omp.json)"


# ==============================================================================
# === go =======================================================================
# ==============================================================================
export PATH="$PATH:$HOME/go/bin"


# ==============================================================================
# === Rust =====================================================================
# ==============================================================================
# rustup は ~/.bashrc に書き足させずに入れる（bin/install.sh）ので、ここで PATH に足す
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"


# ==============================================================================
# === zoxide ===================================================================
# ==============================================================================
export PATH="$HOME/.local/bin:$PATH"
# cdi の fzf を vim 風に操作する：j/k で上下、/ で絞り込み入力、Esc か空欄での Backspace で j/k に戻る（そこで Esc か q を押すと中止）、Enter で移動
# _ZO_FZF_OPTS を設定すると zoxide の既定のオプションは使われなくなるので、既定の分も書いておく
export _ZO_FZF_OPTS="
    --exact --no-sort --cycle --keep-right --border=sharp --height=45%
    --info=inline --layout=reverse --tabstop=1 --exit-0
    --preview='command -p ls -Cp --color=always --group-directories-first {2..}'
    --preview-window=down,30%,sharp
    --no-input
    --bind=ctrl-z:ignore,btab:up,tab:down
    --bind='j:down,k:up,q:abort,/:show-input+unbind(j,k,q,/)'
    --bind='backward-eof:hide-input+rebind(j,k,q,/)'
    --bind='esc:transform:[ \"\$FZF_INPUT_STATE\" = enabled ] && echo \"hide-input+rebind(j,k,q,/)\" || echo abort'
"
eval "$(zoxide init bash --cmd cd)"


# ==============================================================================
# === fzf ======================================================================
# ==============================================================================
[ -f ~/.fzf.bash ] && source ~/.fzf.bash


# ==============================================================================
# === maven ====================================================================
# ==============================================================================
export MVN_DIR="$HOME/.mvn"
[ -s "$MVN_DIR/mvn.sh" ] && \. "$MVN_DIR/mvn.sh"  # This loads mvn
[ -s "$MVN_DIR/bash_completion" ] && \. "$MVN_DIR/bash_completion"  # This loads mvn bash_completion
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64


# ==============================================================================
# === AutoHotKey ===============================================================
# ==============================================================================
# dotfiles リポジトリのルート（この .bashrc の実体は <ルート>/bash/.bashrc にある）
# cd は上で zoxide に置き換えたので builtin cd を使う（新しい zoxide は、プロンプトが出る前に自分の cd が呼ばれると設定の誤りを疑って警告を出す）
DOTFILES="$(builtin cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

# WSL のときだけ、.ahk を Windows のスタートアップフォルダに同期するスクリプトを起動する
if [[ -n "$WSL_DISTRO_NAME" ]] && ! pgrep -f "watch_ahk.sh" > /dev/null; then
    nohup "$DOTFILES/bin/watch_ahk.sh" > /dev/null 2>&1 &
fi


# ==============================================================================
# === GlazeWM ==================================================================
# ==============================================================================
# WSL のときだけ、GlazeWM の設定を Windows のユーザーフォルダに同期するスクリプトを起動する
if [[ -n "$WSL_DISTRO_NAME" ]] && ! pgrep -f "watch_glazewm.sh" > /dev/null; then
    nohup "$DOTFILES/bin/watch_glazewm.sh" > /dev/null 2>&1 &
fi


# ==============================================================================
# === fcitx5 ===================================================================
# ==============================================================================
# WSLg の Linux アプリには Windows の IME が効かないので、Linux 側の IME（fcitx5 と mozc）で日本語を入力する
# 環境変数はこのシェルから起動したアプリにだけ効く（Windows のスタートメニューから開いたアプリには効かない）
if [[ -n "$WSL_DISTRO_NAME" && -n "$DISPLAY" ]] && command -v fcitx5 > /dev/null; then
    export GTK_IM_MODULE=fcitx
    export QT_IM_MODULE=fcitx
    export XMODIFIERS=@im=fcitx
    # WSLg の Wayland（Weston）は IME 用のプロトコルに対応していないので、Wayland のモジュールを外して X11 で動かす
    if ! pgrep -x fcitx5 > /dev/null; then
        fcitx5 -d --disable=wayland > /dev/null 2>&1
    fi
fi


# ==============================================================================
# === WSLg =====================================================================
# ==============================================================================
# GlazeWM などが WSLg のウィンドウを動かしても Linux 側に伝わらず、マウスの位置がずれるので、
# Linux 側（X11）の窓を同じ位置に合わせるスクリプトを起動する
if [[ -n "$WSL_DISTRO_NAME" && -n "$DISPLAY" ]]; then
    # 合わせられるのは X11 の窓だけなので、アプリを Wayland ではなく X11 で動かす
    # GTK と Qt は変数で指定する。WAYLAND_DISPLAY を消すと、それを見て Wayland を選ぶアプリ
    # （winit を使うもの、Electron など）も X11 で動く
    export GDK_BACKEND=x11
    export QT_QPA_PLATFORM=xcb
    unset WAYLAND_DISPLAY
    if ! pgrep -f "watch_wslg.sh" > /dev/null; then
        nohup "$DOTFILES/bin/watch_wslg.sh" > /dev/null 2>&1 &
    fi
fi


# ==============================================================================
# === npm ======================================================================
# ==============================================================================
export PATH="$HOME/.npm-global/bin:$PATH"


# ==============================================================================
# === nvm ======================================================================
# ==============================================================================
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion


# ==============================================================================
# === pyenv ====================================================================
# ==============================================================================
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init --path)"
source ~/.local/bin/myenv/bin/activate  # Auto activate


# ==============================================================================
# === WezTerm ==================================================================
# ==============================================================================
# PROMPT_COMMAND に処理を足して DEBUG trap を仕掛けるので、ほかの設定が終わったこのファイルの
# 最後に置く（途中で仕掛けると、それより後の初期化のコマンドでも trap が動いてしまう）

# WSL のときだけ、WezTerm の設定を Windows のユーザーフォルダに同期するスクリプトを起動する
if [[ -n "$WSL_DISTRO_NAME" ]] && ! pgrep -f "watch_wezterm.sh" > /dev/null; then
    nohup "$DOTFILES/bin/watch_wezterm.sh" > /dev/null 2>&1 &
fi

# タブに実行中のプログラム名と現在のディレクトリを出すため、WezTerm に情報を送る
# WezTerm 以外のターミナルや、出力がターミナルでないときは制御文字を出さない
if [[ "$TERM_PROGRAM" == "WezTerm" && -t 1 ]]; then
    # WezTerm のユーザー変数を設定する（値は base64 で送る）
    __wezterm_set_user_var() {
        printf '\033]1337;SetUserVar=%s=%s\007' "$1" "$(printf '%s' "$2" | base64)"
    }

    # 現在のディレクトリを送る
    __wezterm_set_cwd() {
        printf '\033]7;file://%s%s\033\\' "$HOSTNAME" "$PWD"
    }

    # コマンドを実行する直前に、そのプログラム名を送る（DEBUG trap から呼ぶ）
    # DEBUG trap はパイプの各コマンドや PROMPT_COMMAND の中の関数でも動くので、フラグを使って
    # プロンプトを出してから最初のコマンド（入力したコマンドの先頭）のときだけ送る
    __wezterm_preexec() {
        [[ -n "$__wezterm_skip" || -n "${COMP_LINE-}" ]] && return
        [[ "$BASH_COMMAND" == __wezterm_* ]] && return
        __wezterm_skip=1
        __wezterm_set_user_var WEZTERM_PROG "${BASH_COMMAND%% *}"
    }

    # PROMPT_COMMAND の最初：中の関数（zoxide や oh-my-posh）では送らないようにフラグを立てる
    # 後ろの関数が直前のコマンドの終了ステータスを使うので、$? を変えない
    __wezterm_prompt_start() {
        local status=$?
        __wezterm_skip=1
        return "$status"
    }

    # PROMPT_COMMAND の最後：状態を bash に戻し、次に入力したコマンドで送れるようにフラグを下ろす
    __wezterm_prompt_end() {
        __wezterm_set_cwd
        __wezterm_set_user_var WEZTERM_PROG bash
        __wezterm_skip=
    }

    # .bashrc を読み直したときに二重に足さない
    if [[ "$PROMPT_COMMAND" != *__wezterm_prompt_end* ]]; then
        PROMPT_COMMAND="__wezterm_prompt_start;${PROMPT_COMMAND:+${PROMPT_COMMAND%;};}__wezterm_prompt_end"
    fi
    trap '__wezterm_preexec' DEBUG
fi
