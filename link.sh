#!/bin/bash
ln -sf ~/dotfiles/.bashrc ~/.bashrc
ln -sf ~/dotfiles/.bash_aliases ~/.bash_aliases
ln -sf ~/dotfiles/.dircolors ~/.dircolors
ln -sf ~/dotfiles/.vimrc ~/.vimrc
ln -sfn ~/dotfiles/.vim ~/.vim
ln -sfn ~/dotfiles/.config/nvim ~/.config/nvim
ln -sfn ~/dotfiles/.poshthemes ~/.poshthemes
ln -sfn ~/dotfiles/.config/wezterm /mnt/c/Users/yosuk/.config/wezterm

cat << EOS
設定ファイルを置き換えました
.bashrc
.bash_aliases
.dircolors
.vimrc
.vim/
.config/nvim/
.poshthemes/
.config/wezterm/
EOS
