# -*- mode: sh; sh-shell: zsh -*-

# --- COMPLETION & ANTIDOTE ---

if type brew &>/dev/null; then
  FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
fi

source "$(brew --prefix)/opt/antidote/share/antidote/antidote.zsh"
antidote load "$HOME/.dotfiles/zsh_plugins.txt"

# --- PROMPT ---
autoload -Uz promptinit && promptinit
prompt pure


# --- TOOLS ---
source <(fzf --zsh)

# vim
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
# fi
export EDITOR='vim'
export VISUAL="$EDITOR"

# plugins
eval "$(direnv hook zsh)"

# --- FUNCTIONS ---
function tn {
    local title="${1:-Terminal}"
    local message="${2:-Done at $(date '+%H:%M:%S')}"
    local sound="${3:-default}"

    command terminal-notifier \
        -title "$title" \
        -subtitle "${PWD/#$HOME/~}" \
        -message "$message" \
        -sound "$sound" \
        -group "ghostty" \
        -activate "com.mitchellh.ghostty"
}

# file listings
function preview_stuff() {
    # If no arguments, fall back to list current dir
    if [ $# -eq 0 ]; then
        eza -l --git -T -L 2
        return
    fi

    # Check if it's a directory
    if [ -d "$1" ]; then
        eza -l --git -T -L 2 "$1"
        return
    fi

    local img_exts="jpg jpeg png gif bmp tiff svg webp"
    local extension="${1##*.}"
    if [[ " $img_exts " == *" $extension "* ]]; then
        viu "$1" -w 120
    else
        bat "$1"
    fi
}


# --- ALIASES ---
# git
alias gp="git pull"
alias gP="git push"

# vim
# alias v="nvim"
alias v="vim"
alias src="source ~/.zshrc"
alias zrc="cd ~/.dotfiles && v zshrc"
alias vrc="cd ~/.dotfiles/nvim/ && v"

# tmux
alias trc="tmux source-file ~/.dotfiles/tmux.conf"
(( $+TMUX )) && unset zle_bracketed_paste

alias vv="preview_stuff"
alias t="touch"
alias ll="eza -la --git"
alias lt="eza -l --git -T -L 2"

# python
alias py="python"
