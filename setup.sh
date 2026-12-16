#!/usr/bin/bash

# pull latest dotfiles into a temp directory
path="/tmp/dotfiles$(date +%s)"
rm -rf $path
git clone -q https://github.com/d-lugs/dotfiles.git $path

# go through each dotfile in repo
filelist=$(find $path/dotfiles | cut -d'/' -f5- | grep -vP "^(.git/|README.md|setup.sh)$")

# install nvim config if nvim is installed, otherwise fall back to vimrc
if command -v nvim >/dev/null 2>&1; then
    echo "nvim found, using nvim config."
    filelist=$(echo "$filelist" | grep -vP "^\.vimrc$")
else
    echo "nvim not found, using vimrc."
    filelist=$(echo "$filelist" | grep -vP "^(\.nvimrc|\.config/nvim(/.*)?)$")
fi

# skip tmux config if tmux is not installed
if ! command -v tmux >/dev/null 2>&1; then
    echo "tmux not found, skipping .tmux.conf."
    filelist=$(echo "$filelist" | grep -vP "^\.tmux\.conf$")
fi

# print diff, get user confirmation before writing
write_file(){
    diff $path/dotfiles/$file ~/$file 2>/dev/null
    while true; do
        read -p "Write to ~/$file? (y/n) " yn </dev/tty
        case $yn in
            [Yy]*)
                mkdir -p ~/$(dirname $file)
                cp -frv $path/dotfiles/$file ~/$file
                return 0 ;;
            [Nn]*)
                echo -e "Skipping $(basename $1)..."
                return 0 ;;
        esac
    done
}

# check if file contains changes or exists
check_file(){
    if cmp -s -- $path/dotfiles/$file ~/$file 2>/dev/null && [ -e ~/$file ]; then
        return
    elif [ -e ~/$file ]; then
        echo -e "\nChanges to ~/$file found."
        write_file $file
    else
        echo -e "\n~/$file not found."
        write_file $file
    fi
}

for file in $filelist; do
    if [ -d $path/dotfiles/$file ]; then
        continue # later: add functionality to skip entire dir
    elif [ -f $path/dotfiles/$file ]; then
        check_file $file
    fi
done

echo -e "\nDotfiles are up to date.\n"

# source and clean up
source ~/.bashrc
rm -rf $path
