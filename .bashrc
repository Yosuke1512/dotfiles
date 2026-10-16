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

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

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
# eval "$(oh-my-posh init bash --config ~/.poshthemes/catppuccin.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/cloud-context.omp.json)"
eval "$(oh-my-posh init bash --config ~/.poshthemes/craver.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/dracula.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/huvix.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/jblab_2021.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/larserikfinholt.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/material.omp.json)"
# eval "$(oh-my-posh init bash --config ~/.poshthemes/nordtron.omp.json)"


# ==============================================================================
# === Wezterm ==================================================================
# ==============================================================================

# 1. 情報を Wezterm に送る汎用関数
__wezterm_osc() {
    printf '\033]1337;SetUserVar=%s=%s\007' "$1" "$(echo -n "$2" | base64)"
}

# 2. コマンド実行直前に実行名を送る
__wezterm_preexec() {
    # 制御用コマンドや printf 自体は無視
    [[ "$BASH_COMMAND" =~ ^(__wezterm|printf|echo) ]] && return
    __wezterm_osc "WEZTERM_PROG" "${BASH_COMMAND%% *}"
}
trap '__wezterm_preexec' DEBUG

# 3. プロンプト表示直前（コマンド終了後）に状態をリセット
# OMPのフックの後に実行されるよう、単純に末尾に追加
__wezterm_set_cwd() { printf '\033]7;file://%s%s\033\\' "$HOSTNAME" "$PWD"; }
__wezterm_set_bash() { __wezterm_osc "WEZTERM_PROG" "bash"; }

# PROMPT_COMMAND への統合（重複防止付き）
[[ "$PROMPT_COMMAND" != *"__wezterm_set_bash"* ]] && \
    PROMPT_COMMAND="${PROMPT_COMMAND%;};__wezterm_set_cwd;__wezterm_set_bash"


# ==============================================================================
# === go =======================================================================
# ==============================================================================
export PATH="$PATH:$HOME/go/bin"


# ==============================================================================
# === zoxide ===================================================================
# ==============================================================================
export PATH="$HOME/.local/bin:$PATH"
eval "$(zoxide init bash --cmd cd)"


# ==============================================================================
# === fzf ======================================================================
# ==============================================================================
[ -f ~/.fzf.bash ] && source ~/.fzf.bash


# ==============================================================================
# === chafa ====================================================================
# ==============================================================================
alias img='chafa --format=iterm'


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
if ! pgrep -f "watch_ahk.sh" > /dev/null; then
    nohup ~/watch_ahk.sh > /dev/null 2>&1 &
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
